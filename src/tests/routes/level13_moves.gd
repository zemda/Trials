extends DashRoute
## What Level 13 asks behind its old door: stay with a lamp that travels, feed it, and hop the floor it makes.

var busy := false
var tend: Array[Lantern] = []
var least := 60
var tending := false
## does not run into a press that is down
var wary := false
## the step he stands on, left and right cell
var stand := [0.0, 0.0]


func x() -> float:
	return player().global_position.x / 16.0 if player() else -1.0


func y() -> float:
	return player().global_position.y / 16.0 if player() else -1.0


func dead() -> bool:
	return interrupted() or player().is_dead


func ground() -> bool:
	return not dead() and player().is_on_floor()


func till(done: Callable, most := 240) -> bool:
	for i in most:
		if dead():
			return false
		if done.call():
			return true
		await physics_frames(1)
	return not dead() and done.call()


func lamp(cell_x: int, cell_y: int) -> Lantern:
	var best: Lantern = null
	var at := Vector2(cell_x + 0.5, cell_y + 0.125) * 16.0
	for node: Node2D in get_tree().get_nodes_in_group(Lantern.GROUP):
		if best == null or node.light_position().distance_to(at) < best.light_position().distance_to(at):
			best = node as Lantern
	return best


func rail(cell_x: int, cell_y: int) -> Lantern:
	var at := Vector2(cell_x + 0.5, cell_y + 0.5) * 16.0
	var best: Lantern = null
	var closest := INF
	for node: Node in get_tree().get_nodes_in_group(Lantern.GROUP):
		var root: Node = node.get_parent().get_parent()
		if "points" in root and root.global_position.distance_to(at) < closest:
			closest = root.global_position.distance_to(at)
			best = node as Lantern
	return best


func left(l: Lantern) -> int:
	return l._left


func lx(l: Lantern) -> float:
	return l.light_position().x / 16.0


func ly(l: Lantern) -> float:
	return l.light_position().y / 16.0


func chest() -> Vector2:
	return player().global_position + Vector2(0, -14)


func clear(at: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(chest(), at, 1)
	query.exclude = [player().get_rid()]
	return player().get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func solid(cell_x: float, cell_y: float) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = Vector2(cell_x + 0.5, cell_y + 0.5) * 16.0
	query.collision_mask = 1
	return not dead() and not player().get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func saw_at(cell_x: float, cell_y: float) -> RailSaw:
	var at := Vector2(cell_x + 0.5, cell_y + 0.5) * 16.0
	var best: RailSaw = null
	for node: Node in get_tree().root.find_children("*", "RailSaw", true, false):
		if best == null or node.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = node as RailSaw
	return best


func foe(cell_x: float, cell_y: float) -> Spider:
	var at := Vector2(cell_x + 0.5, cell_y + 0.5) * 16.0
	var best: Spider = null
	for node: Node in get_tree().root.find_children("*", "Node2D", true, false):
		if node is Spider and (best == null or node.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = node as Spider
	return best


## a click that does not wait for the shot, a lamp off the screen is aimed at along the way to it
func click_at(cell_x: float, cell_y: float) -> void:
	if _mouse_down:
		_click(false)
	var from := grappling_hook().global_position
	var way := Vector2(cell_x, cell_y) * T - from
	var on_screen := screen_rect().grow(-4.0)
	var share := 1.0
	while share > 0.05 and not on_screen.has_point(from + way * share):
		share -= 0.05
	point_mouse_at(from + way * share)
	_click(true)


func unclick() -> void:
	_click(false)


## a new leg or room starts with no lamp in care
func forget_lamps() -> void:
	tend = []
	stand = [0.0, 0.0]
	wary = false
	busy = false


func tap_jump(held := 14) -> void:
	press(&"move_up")
	await physics_frames(held)
	release(&"move_up")


## shoots a lamp, moving or not, ahead of its way
func fire(l: Lantern) -> void:
	if busy or dead():
		return
	busy = true
	var a := l.light_position()
	await physics_frames(1)
	if not dead():
		var v := l.light_position() - a
		var t := l.light_position().distance_to(chest()) / 13.3 + 1.0
		var at := (l.light_position() + v * t) / 16.0
		click_at(at.x, at.y)
		for i in int(t) + 8:
			await physics_frames(1)
			if dead() or l._left > l._total - 2:
				break
		unclick()
		await physics_frames(3)
	busy = false


## feeds the lamps in tend whenever they burn low and the line is free
func keep(lamps: Array[Lantern], below := 60) -> void:
	tend = lamps
	least = below
	if tending:
		return
	tending = true
	while not interrupted():
		await physics_frames(1)
		if dead() or busy:
			continue
		for l in tend:
			if l._left < least and l.light_position().distance_to(chest()) < 470.0 and clear(l.light_position()):
				fire(l)
				break
	tending = false


func dash_to(dx: int, dy: int) -> void:
	hold(dx)
	if dy < 0:
		press(&"move_up")
	elif dy > 0:
		press(&"move_down")
	press(&"dash")
	await physics_frames(3)
	release(&"dash")
	if dy < 0:
		release(&"move_up")
	elif dy > 0:
		release(&"move_down")


## stays with a moving light, takes the leaps [from, to, jump ticks, dash after] once the landing will be lit
func escort(l: Lantern, goal: float, leaps := [], lead := 1.5, reach := 3.6, run_up := 1.7) -> bool:
	var side := 1 if goal > x() else -1
	var next := 0
	var was := lx(l)
	for i in 3000:
		if dead():
			return false
		var drift := (lx(l) - was) * side
		was = lx(l)
		if (goal - x()) * side <= 0.0:
			return true
		if next < leaps.size() and ground() and (x() - leaps[next][0]) * side >= -run_up - 0.3:
			var leap: Array = leaps[next]
			var span := absf(leap[1] - x()) / 0.229
			var here := maxf((leap[0] - x()) * side, 0.0) / 0.229
			var open := not wary or clear(Vector2((leap[1] + side * 1.5) * 16.0, chest().y))
			if open and (lx(l) - leap[1]) * side + maxf(drift, 0.0) * span * 0.8 + reach >= 0.4 and (lx(l) - leap[0]) * side + drift * here + reach >= 0.4:
				hold(side)
				if (x() - leap[0]) * side >= -0.4:
					tap_jump(leap[2])
					next += 1
					var base := y()
					if leap.size() > 3:
						await physics_frames(leap[3])
						await dash_to(side, 0)
					await physics_frames(4)
					for k in 90:
						if dead() or ground():
							break
						if leap.size() < 4:
							push_to(leap[1] + 0.9 * side, base)
						await physics_frames(1)
					continue
			else:
				var back: float = (x() - leap[0]) * side + run_up
				hold(-side if back > 0.3 else 0)
		else:
			var gap := (lx(l) - x()) * side + lead
			if wary and not clear(chest() + Vector2(side * 44.0, 0.0)):
				hold(0)
			else:
				hold(side if gap > 0.3 else (-side if gap < -1.5 else 0))
		await physics_frames(1)
	return false


## in the air: the push that brings the feet to that spot
func push_to(to: float, f: float) -> void:
	var v := player().velocity
	var over := f * 16.0 - player().global_position.y
	var left_time := (-v.y + sqrt(maxf(v.y * v.y + 1960.0 * over, 0.0))) / 980.0
	var need := (to * 16.0 - player().global_position.x) / maxf(left_time, 0.05)
	hold(0 if absf(need - v.x) < 12.0 else (1 if need > v.x else -1))


func dark_ahead(to: float) -> bool:
	var ahead := x() + signf(to - x()) * 1.3
	return absf(to - x()) > 0.3 and ahead > stand[0] and ahead < stand[1] + 1.0 and not solid(floorf(ahead), roundf(y() + 0.2))


func hold_at(at: float) -> void:
	var v := player().velocity.x
	var d := at - x()
	if absf(d) < 0.2 or d * v > 0.0 and v * v / 96000.0 > absf(d) - 0.15:
		hold(0)
	else:
		hold(1 if d > 0.0 else -1)


## from the step in stand to the step a..b with floor f, as soon as it is there
func hop(a: float, b: float, f: float, held := 14, most := 200, dash := 0, edge := -1.0) -> bool:
	var mid := (a + b + 1.0) / 2.0
	var side := 1 if mid > x() else -1
	var rim := edge
	var pre := x()
	if edge < 0.0 and stand[1] > 0.0:
		rim = stand[0] + 0.5 if side < 0 else stand[1] + 0.5
	elif edge < 0.0:
		rim = x()
	var high := (y() - f) * 16.0
	var lift := 370.0 if held > 10 else 300.0
	var air := (lift + sqrt(maxf(lift * lift - 1960.0 * high, 0.0))) / 980.0
	var want := absf(mid - rim) * 16.0 / maxf(air, 0.1)
	if edge < 0.0 and high > 4.0 and dash == 0 and stand[1] > 0.0:
		var climb := (lift - sqrt(maxf(lift * lift - 1960.0 * high, 0.0))) / 980.0
		var near := b + 1.0 if side < 0 else a
		for i in 4:
			var far := near - side * (0.8 + climb * want / 16.0)
			rim = clampf(maxf(rim, far) if side < 0 else minf(rim, far), stand[0] + 0.3, stand[1] + 0.7)
			want = absf(mid - rim) * 16.0 / maxf(air, 0.1)
	if stand[1] > 0.0:
		pre = clampf(rim - side * (0.15 + minf(want * want / 64000.0, 1.6)), stand[0] + 0.2, stand[1] + 0.8)
	var lit := false
	for i in most:
		if dead():
			return false
		if solid(roundi(mid - 0.5), f):
			lit = true
			break
		if dark_ahead(pre):
			hold(0)
		else:
			hold_at(pre)
		await physics_frames(1)
	if not lit:
		return false
	if want < 190.0 and stand[1] > 0.0 and (rim - x()) * side < 0.35:
		for i in 40:
			if absf(x() - pre) < 0.25 and absf(player().velocity.x) < 60.0 or not ground():
				break
			hold_at(pre)
			await physics_frames(1)
	for i in 60:
		if (x() - rim) * side > -0.05 or not ground():
			break
		hold(side if player().velocity.x * side < want - 33.0 else 0)
		await physics_frames(1)
	press(&"move_up")
	for i in 117:
		if i == held:
			release(&"move_up")
		if dead():
			release(&"move_up")
			return false
		push_to(mid, f)
		if dash and i == dash + 17:
			await dash_to(side, -1)
		await physics_frames(1)
		if i > 3 and ground() and absf(y() - f) < 0.3 and x() > a - 0.3 and x() < b + 1.3:
			release(&"move_up")
			hold(0)
			stand = [a, b]
			return true
	return false


## a flight: jump, dash across, glide until x passes land
func fly(side: int, land: float, held := 14, dash_after := 16, glide := false) -> void:
	hold(side)
	tap_jump(held)
	await physics_frames(dash_after)
	await dash_to(side, 0)
	await physics_frames(8)
	if glide:
		press(&"move_up")
	await till(func() -> bool: return ground() or (x() - land) * side > 0.0, 200)
	release(&"move_up")
