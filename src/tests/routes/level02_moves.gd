extends LevelRoute
## lifts, ropes, doors and bombs of the ruin of Level 2, flights are predicted before the key is chosen

const KEYS: Array[int] = [-1, 0, 1]
const DEEP := -17.0

## a swing is let go only when faster than this, in cells a second, and slower than the next
var swing_least := 0.0
var swing_quick := 99.0
## degrees a swing is held down to, 0 for no limit
var swing_steady := 0.0
## [from, to] cells of the doors a flight goes through
var doors: Array = []
## [from row, to row, min x, max x] a falling flight has to pass
var gate: Array = []
## [min x, max x] a flight cannot leave
var span: Array = []
## doors a flight must not touch
var wrong_doors: Array[Vector2] = []


class Flight:
	var p: Vector2
	var v: Vector2
	var used := -1
	var walls: Array = []
	var still := 0

	func _init(at_: Vector2, speed: Vector2) -> void:
		p = at_
		v = speed

	func go(key: int, ports: Array) -> Vector2:
		if still > 0:
			still -= 1
			return p / 16.0
		v.y = minf(v.y + 980.0 / 60.0, 1200.0)
		v.x = move_toward(v.x, key * 220.0, 5.0)
		p += v / 60.0
		if walls and (p.x < walls[0] * 16.0 + 7.0 or p.x > walls[1] * 16.0 - 7.0):
			p.x = clampf(p.x, walls[0] * 16.0 + 7.0, walls[1] * 16.0 - 7.0)
			v.x = 0.0
		for i in ports.size():
			var d: Vector2 = p / 16.0 - ports[i][0]
			if i != used and Vector2(d.x / 1.55, d.y / 2.0).length() < 1.0:
				p = ports[i][1] * 16.0
				v = Vector2.ZERO
				still = 6
				used = i
		return p / 16.0


func x() -> float:
	return cell().x


func y() -> float:
	return cell().y


func air(most := 160) -> bool:
	await wait(5)
	return await until(func() -> bool: return player().is_on_floor(), most)


func leave_the_floor() -> void:
	await until(func() -> bool: return not player().is_on_floor(), 60)


func rope_at(cx: float, row: float) -> Rope:
	return nearest("Rope", Vector2(cx, row)) as Rope


func lift_pos(lift: Node2D) -> Vector2:
	return (lift.get_node("PathFollow2D") as Node2D).global_position / T


## where a lift will be in `later` ticks
func lift_ahead(lift: Node2D, later: int) -> Vector2:
	var path := lift as Path2D
	var follow := lift.get_node("PathFollow2D") as PathFollow2D
	var along := fposmod(follow.progress + float(lift.get("loop_speed")) * 2.0 * later, path.curve.get_baked_length())
	return (path.global_transform * path.curve.sample_baked(along)) / T


func goal_of(lift: Node2D) -> Callable:
	return func(k: int) -> Vector2: return lift_ahead(lift, k)


func goal_at(gx: float, gy: float) -> Callable:
	return func(_k: int) -> Vector2: return Vector2(gx, gy)


func lift_at(cx: float, row: float) -> Node2D:
	var best: Node2D = null
	for node: Node2D in all_of("MovingPlatform"):
		if best == null or lift_pos(node).distance_to(Vector2(cx, row)) < lift_pos(best).distance_to(Vector2(cx, row)):
			best = node
	return best


func bomb_at(cx: float, row: float) -> Node2D:
	return nearest("Assasin", Vector2(cx, row))


func bomb_gap(bomb: Node2D) -> float:
	return absf(bomb.global_position.x / T - x()) if is_instance_valid(bomb) else 99.0


func thrown() -> bool:
	return player().is_in_knockback()


func on_the_row(row: float) -> bool:
	return not interrupted() and absf(y() - row) < 0.6


func stands_on(lift: Node2D) -> bool:
	var at_ := lift_pos(lift)
	return not interrupted() and absf(y() - at_.y) < 0.7 and x() > at_.x - 0.6 and x() < at_.x + 4.6


## x where the feet come down through the goal's row, minus the goal; INF: never above it, or not through the gate
func come_down(p: Vector2, v: Vector2, key: int, goal: Callable, lead := 0, strict := false, most := 200) -> float:
	var flight := Flight.new(p, v)
	flight.walls = span
	var over := not strict
	for k in most:
		var c := flight.go(key, doors)
		var feet := c.y + FEET / T
		if gate and feet > gate[0] and feet < gate[1] and (c.x < gate[2] or c.x > gate[3]):
			return INF
		var g: Vector2 = goal.call(k + lead)
		if feet < g.y - 0.05:
			over = true
		elif not over and c.x > g.x - 0.5 and c.x < g.x + 3.5 and feet - 1.95 < g.y + 1.0:
			return INF
		if flight.v.y > 0.0 and feet >= g.y:
			return c.x - g.x if over else INF
	return INF


## flies with the key whose flight ends nearest to the goal
func aim(goal: Callable, dir := 0, most := 300, careful := false) -> void:
	hold(dir)
	await until(func() -> bool: return not thrown(), 30)
	for n in most:
		if interrupted() or (n > 4 and (player().is_on_floor() or thrown())):
			break
		var best := dir
		var err := INF
		for d: int in [0, -1, 1]:
			var miss := absf(come_down(player().global_position, player().velocity, d, goal, 0, careful))
			if miss < err - 0.02:
				best = d
				err = miss
		hold(best)
		await step()
		release_jump_after_the_peak()
	hold(0)


func aim_at(gx: float, gy: float, dir := 0) -> void:
	await aim(goal_at(gx, gy), dir)


func jump_to(from_x: float, dir: int, to: float, row: float) -> bool:
	await run_to(from_x, dir)
	await jump()
	await aim_at(to, row, dir)
	return on_the_row(row)


func fits(start: Vector2, d: int, goal: Callable, lo: float, hi: float, lead := 7) -> bool:
	var least := INF
	var most := -INF
	for key: int in KEYS:
		var miss := come_down((start - Vector2(0, FEET / T)) * T, Vector2(d * 215.0, -370.0), key, goal, lead, true, 160)
		if miss < INF:
			least = minf(least, miss)
			most = maxf(most, miss)
	return least < hi - 0.3 and most > lo + 0.3


## from a lift, or from the floor edge, to a goal as soon as a flight exists
func hop(under: Node2D, edge: float, dirs: Array, goal: Callable, lo: float, hi: float, wide := 3.0, most := 1200) -> bool:
	for n in most:
		if interrupted():
			return false
		for d: int in dirs:
			var rim := (wide - 0.3) if d > 0 else 0.3
			var start := Vector2(edge, y()) if under == null else lift_ahead(under, 7) + Vector2(rim, 0.0)
			var lead := 7 if under != null else int(absf(x() - edge) * 4.4) + 4
			if fits(start, d, goal, lo, hi, lead):
				hold(d)
				await until(func() -> bool: return (x() - (edge if under == null else lift_pos(under).x + rim)) * d > -0.25, 60)
				await jump()
				await aim(func(k: int) -> Vector2: return goal.call(k) + Vector2((lo + hi) / 2.0, 0.0), d)
				return not interrupted()
		steer(edge - dirs[0] * 1.8 if under == null else lift_pos(under).x + wide / 2.0 - dirs[0] * 0.8, 3.0)
		await step()
	return false


func ride(lift: Node2D, offset: float, done: Callable, most := 900) -> void:
	for k in most:
		if interrupted() or done.call():
			return
		steer(lift_pos(lift).x + offset, 3.0)
		await step()


func catch_rope(rope: Rope, dir: int, most := 90) -> bool:
	hold(dir)
	await until(func() -> bool: return absf(rope.global_position.x / T - x()) < 3.2 or player().is_on_floor(), 60)
	return await grab(rope, most)


func pump(velocity_x: float, i: int, dir: int) -> int:
	return int(signf(velocity_x)) if absf(velocity_x) > 12.0 else (dir if i < 20 else 0)


## swings until a flight from here hits
func swing_until(rope: Rope, dir: int, hit: Callable, most := 900) -> bool:
	for i in most:
		if interrupted() or not rope.is_held():
			return false
		var v := player().velocity
		if v.x * dir > swing_least * T and absf(v.x) < swing_quick * T and i > 6:
			var flight := Flight.new(player().global_position, v + rope.jump_impulse(v))
			for k in 100:
				var c := flight.go(dir, doors)
				if hit.call(c + Vector2(0, FEET / T), k, flight.v.y):
					await jump_off_rope(dir)
					return true
		var key := pump(v.x, i, dir)
		if swing_steady > 0.0:
			var high := v.length_squared() / T / T / 2.0 - 61.25 * (y() + 1.94 - 0.97 - rope.global_position.y / T)
			if high > -61.25 * (rope.held_length() / T * cos(deg_to_rad(swing_steady)) + 0.9):
				key = -key
		hold(key)
		await step()
	return false


func onto_floor(rope: Rope, dir: int, row: float, x0: float, x1: float) -> bool:
	return await swing_until(rope, dir, func(p: Vector2, _k: int, vy: float) -> bool: return vy > 0.0 and p.y >= row and p.y < row + 1.2 and p.x > x0 and p.x < x1)


func onto_lift(rope: Rope, dir: int, lift: Node2D, wide := 3.0) -> bool:
	var lands := func(p: Vector2, k: int, vy: float) -> bool:
		var s := lift_ahead(lift, k)
		return vy > 0.0 and p.y >= s.y - 0.1 and p.y < s.y + 0.9 and p.x > s.x + 0.4 and p.x < s.x + wide - 0.4
	if not await swing_until(rope, dir, lands):
		return false
	await aim(func(k: int) -> Vector2: return lift_ahead(lift, k) + Vector2(wide / 2.0, 0), dir)
	return stands_on(lift)


func onto_point(rope: Rope, dir: int, point: Vector2, slack := 0.8) -> bool:
	return await swing_until(rope, dir, func(p: Vector2, _k: int, _v: float) -> bool: return (p - Vector2(0, FEET / T)).distance_to(point) < slack)


## the way over a row of lifts with the earliest arrival: [tick to jump, lift to land on]
func plan(lifts: Array[Node2D], k0: int, first: int, pitch: int, goal_x: float, goal_row: float, margin := 12, most := 640) -> Array:
	var n := lifts.size()
	var rows: Array[PackedFloat32Array] = []
	for lift in lifts:
		var r := PackedFloat32Array()
		for i in most + 90:
			r.append(lift_ahead(lift, i).y)
		rows.append(r)
	var since: Array[PackedInt32Array] = []
	var came := {}
	for k in n:
		var a := PackedInt32Array()
		a.resize(most + 90)
		a.fill(-1)
		since.append(a)
	if k0 >= 0:
		since[k0][0] = 0
	for t in most:
		for k in range(-1, n):
			if k < 0 and k0 >= 0:
				continue
			if k >= 0 and since[k][t] < 0 and came.has([k, t]):
				since[k][t] = t
			var s: int = 0 if k < 0 else since[k][t]
			if k >= 0:
				if s < 0 or rows[k][t] > DEEP:
					continue
				if since[k][t + 1] < 0:
					since[k][t + 1] = s
			if t - s < 8:
				continue
			var y0: float = goal_row if k < 0 else rows[k][t]
			for j: int in [k + 1, k + 2, k]:
				if j < 0 or j > n:
					continue
				var m := -1
				var above := false
				for i in range(14, 62):
					var py := y0 - 23.125 * i / 60.0 + 61.25 * i * (i + 1) / 7200.0
					if -23.125 + 61.25 * i / 60.0 > 0.0:
						var to: float = goal_row if j == n else rows[j][t + i]
						if not above and py > to - 0.2:
							break
						above = true
						if py >= to:
							m = i
							break
				if m < 0:
					continue
				var far := (4.0 if j == k + 1 else (8.0 if j == k + 2 else 0.0)) if k >= 0 else pitch * j + 3.5
				if j == n:
					far = goal_x + 0.6 - (first + pitch * k + 2.0)
				if far * 60.0 / m > (11.0 if j == k + 2 and j < n else 11.8):
					continue
				if j == k + 2 and k >= 0 and j < n and _bumps(rows[k + 1], t, m, y0, far):
					continue
				if j == n:
					var way := [[t, j]]
					var at_k := k
					var at_s := s
					while came.has([at_k, at_s]) and at_s > 0:
						var c: Array = came[[at_k, at_s]]
						way.push_front([c[0], at_k])
						at_k = c[1]
						at_s = c[2]
					return way
				if rows[j][t + m] > DEEP - 0.7 or rows[j][t + m + margin] > DEEP:
					continue
				if not came.has([j, t + m]):
					came[[j, t + m]] = [t, k, s]
	return []


## does the way over the lift between two others touch it
func _bumps(row: PackedFloat32Array, t: int, m: int, y0: float, far: float) -> bool:
	for i in range(1, m):
		var gone := far * i / m
		if gone < 1.8 or gone > 6.4:
			continue
		var feet := y0 - 23.125 * i / 60.0 + 61.25 * i * (i + 1) / 7200.0
		if feet > row[t + i] - 0.3 and feet - 2.0 < row[t + i] + 1.0:
			return true
	return false


## hops along lifts that pass a wave through, `pitch` cells apart, to the floor at the far end
func surf(first: int, count: int, pitch: int, goal: float, row: float) -> bool:
	var lifts: Array[Node2D] = []
	for k in count:
		lifts.append(lift_at(first + pitch * k, -20))
	var k := -1
	for jumps in 40:
		var way := []
		for margin: int in [26, 20, 15, 10]:
			way = plan(lifts, k, first, pitch, goal, row, margin)
			if way:
				break
		if way.is_empty():
			return false
		var t0 := Engine.get_physics_frames()
		var j: int = way[0][1]
		for i in 1200:
			var now := Engine.get_physics_frames() - t0
			if now >= way[0][0]:
				break
			if now >= way[0][0] - 6 and j != k:
				hold(1)
			else:
				steer(first + pitch * k + 1.2 if k >= 0 else first - 2.2, 3.0)
			await step()
			if interrupted():
				return false
		await jump()
		if j == count:
			await aim_at(goal + 0.8, row, 1)
			return on_the_row(row)
		await aim(func(i: int) -> Vector2: return lift_ahead(lifts[j], i) + Vector2(1.3, 0), 1 if j != k else 0)
		if not stands_on(lifts[j]):
			j = -1
			for i in count:
				if stands_on(lifts[i]) and x() > lift_pos(lifts[i]).x - 0.5 and x() < lift_pos(lifts[i]).x + 3.5:
					j = i
			if j < 0:
				return false
		k = j
	return false


## the first key, how long, the second key of a flight that touches no wrong door and comes down on the lift
func dodge_plan(p: Vector2, v: Vector2, dir: int, goal: Callable, lo: float, hi: float) -> Array:
	var best := []
	var err := INF
	for n in range(0, 49, 3):
		for second: int in [0, -dir]:
			var flight := Flight.new(p, v)
			var clear := 9.0
			for k in 80:
				var c := flight.go(dir if k < n else second, [])
				for door in wrong_doors:
					clear = minf(clear, Vector2((c.x - door.x) / 1.55, (c.y - door.y) / 2.0).length())
				if clear < 1.12:
					break
				var g: Vector2 = goal.call(k)
				if flight.v.y > 0.0 and c.y + FEET / T >= g.y:
					var miss := absf(c.x - g.x - (lo + hi) / 2.0) - minf(clear, 1.5) * 2.0
					if c.x - g.x > lo and c.x - g.x < hi and miss < err:
						err = miss
						best = [dir, n, second]
					break
	return best


## walks the lift under a door until a jump round it exists
func dodge(under: Node2D, dir: int, wide: float, goal: Callable, lo: float, hi: float, past: float) -> bool:
	var forth := false
	for n in 900:
		if interrupted() or absf(x() - lift_pos(under).x) > 9.0:
			return false
		if (x() - past) * dir > 0.0:
			return true
		if player().is_on_floor():
			var v := Vector2(player().velocity.x, -370.0)
			var way := dodge_plan(player().global_position, v, dir, goal, lo, hi)
			if way and (_dodge_end(player().global_position, v, way, goal) - past) * dir > 0.0:
				await jump()
				for k in 80:
					way = dodge_plan(player().global_position, player().velocity, dir, goal, lo, hi)
					if way:
						hold(way[0] if way[1] > 0 else way[2])
					await step()
					release_jump_after_the_peak()
					if interrupted() or player().is_on_floor():
						break
				hold(0)
				return not interrupted()
		var near_end := lift_pos(under).x + (0.9 if dir < 0 else wide - 0.9)
		var far_end := lift_pos(under).x + (wide - 1.5 if dir < 0 else 1.5)
		if absf(x() - far_end) < 0.3:
			forth = true
		if (x() - near_end) * dir > -0.3:
			forth = false
		steer(near_end if forth else far_end, 3.0)
		await step()
	return false


func _dodge_end(p: Vector2, v: Vector2, way: Array, goal: Callable) -> float:
	var flight := Flight.new(p, v)
	for k in 80:
		var c := flight.go(way[0] if k < way[1] else way[2], [])
		if flight.v.y > 0.0 and c.y + FEET / T >= goal.call(k).y:
			return c.x
	return 0.0


## until the bomb has burst or `done` holds for it, without a lambda that outlives it
func until_bomb(bomb: Node2D, done: Callable, most: int) -> void:
	var seen: WeakRef = weakref(bomb)
	await until(func() -> bool:
		var live := seen.get_ref() as Node2D
		return live == null or done.call(live), most)
