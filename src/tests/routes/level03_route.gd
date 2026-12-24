extends LevelRoute
## Level 3

const RAIL_LEDGE_X := 121.5
const CP2 := Vector2(169.5, -36)
const RAIL_RELEASE_X := 163.0
const CHAIN_START_X := 205.2
const FLAG_PIER := Vector2(304, -65)
const FLAG_SAILS := Vector2(508, -60)
const FLAG_GALLERY := Vector2(829, -60)
const FLAG_PATERNOSTER := Vector2(602, -124)
const FLAG_HULK := Vector2(470, -150)
const EXIT_X := 236.5
## from the player's origin up to where the hook leaves him, in px
const MUZZLE := Vector2(0, -13)
## from a carriage to the point under it, in px
const STRAP := Vector2(2, 18)
const HOOK_REACH := 490.0

# cells of the longer level, counted from his origin
var _aim := Vector2.INF
var _next_aim := Vector2.INF
var _let_go_next := false
var _up_was_held := false


func _init() -> void:
	super("res://levels/level03/Level03.tscn")
	leg("ascent", _ascent)
	leg("summit", _summit, CP2)
	new_leg("pier", _pier_leg, FLAG_PIER)
	new_leg("relay", _relay_leg, FLAG_SAILS)
	new_leg("shutters", _shutters_leg, FLAG_GALLERY)
	new_leg("shrouds", _shrouds_leg, FLAG_PATERNOSTER)
	new_leg("trams", _trams_leg, FLAG_HULK)


func _ascent() -> bool:
	return await play_ascent() and await play_rail() and await until_taken(60)


func _summit() -> bool:
	_start_keys()
	if not await play_summit():
		return false
	await _bow()
	await _storeys()
	return await _reach_the_flag()


func _pier_leg() -> bool:
	_start_keys()
	await _pier()
	await _portholes()
	await _planks()
	return await _reach_the_flag()


func _relay_leg() -> bool:
	_start_keys()
	await _hold_on()
	await _relay()
	return await _reach_the_flag()


func _shutters_leg() -> bool:
	_start_keys()
	await _gallery()
	await _paternoster_low()
	await _shutters()
	return await _reach_the_flag()


func _shrouds_leg() -> bool:
	_start_keys()
	await _paternoster_high()
	await _shrouds()
	return await _reach_the_flag()


func _trams_leg() -> bool:
	_start_keys()
	await _three_trams()
	await _till(func() -> bool: return level.is_completed(), func() -> int: return signi(roundi(EXIT_X - _x())), "walk into the ring", 300)
	return level.is_completed() or fail("missed the exit")


func point_near(near: Vector2) -> HookPoint:
	var best: HookPoint = null
	for node in all_of("HookPoint"):
		if node is RailHook:
			continue
		var point := node as HookPoint
		if best == null or point.global_position.distance_to(near * T) < best.global_position.distance_to(near * T):
			best = point
	return best


func rail_near(near: Vector2) -> RailHook:
	return nearest("RailHook", near) as RailHook


func bite(point: HookPoint) -> Vector2:
	var shape: Node2D = point.get_node("CollisionShape2D")
	return shape.global_position + point.global_transform.y.normalized() * 2.5


func strap(rail: RailHook) -> Vector2:
	return bite(rail.hook_point())


func hook_onto(target: Vector2, frames := 45) -> bool:
	if not await until(func() -> bool: return screen_rect().has_point(target), 90):
		return fail("target never came on screen")
	return await shoot(target) and await hooked_within(frames)


func wait_for_camera(max_frames := 90) -> void:
	var prev := screen_rect().position
	var still := 0
	for i in max_frames:
		await step()
		var now := screen_rect().position
		if now.distance_to(prev) < 0.5:
			still += 1
			if still >= 3:
				return
		else:
			still = 0
		prev = now


func hop_platform(jump_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_and_jump_at(jump_x, 1, 180):
		return false
	var target_x := (min_x + max_x) * 0.5
	for i in 150:
		if player().velocity.y <= 0.0 and cell().x < target_x:
			hold(1)
		else:
			steer(target_x)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return landed_on(row, min_x, max_x)
	hold(0)
	return landed_on(row, min_x, max_x)


func play_ascent() -> bool:
	if not await until(func() -> bool: return player().is_on_floor(), 120):
		return fail("ascent: land at spawn")
	var hp2 := point_near(Vector2(15, -22))
	var hp3 := point_near(Vector2(23, -36))
	var hp4 := point_near(Vector2(37, -53))
	var hp5 := point_near(Vector2(120, -60))
	if not await hook_onto(bite(hp2)):
		return false
	if not await until(func() -> bool: return screen_rect().has_point(bite(hp3)), 180):
		return fail("ascent: wait for hp3")
	if not await hook_onto(bite(hp3)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().y <= -40.0 and screen_rect().has_point(bite(hp4)), 180):
		return fail("ascent: rise to hp4")
	hold(-1)
	if not await hook_onto(bite(hp4)):
		return false
	if not await until(func() -> bool: return cell().x >= 32.0 and cell().y <= -56.0 and player().velocity.x > 80.0, 240):
		return fail("ascent: swing over roof")
	await let_go()
	if not await steer_to(39.0, -53.0, 36.8, 42.2, 180):
		return fail("ascent: land on roof")
	if not await stand_at(39.0):
		return fail("ascent: settle on roof")
	var hops := [
		[40.6, -46.125, 51.0, 57.0],
		[55.6, -49.25, 61.2, 64.6],
		[63.2, -43.625, 72.5, 75.3],
		[74.5, -47.19, 80.9, 83.7],
		[82.9, -49.88, 89.1, 91.9],
		[91.1, -52.56, 97.6, 106.4],
	]
	for hop in hops:
		if not await hop_platform(hop[0], hop[1], hop[2], hop[3]):
			return fail("ascent: hop from %.1f to %.1f" % [hop[0], hop[2]])
	if not await run_and_jump_at(105.5, 1, 180):
		return fail("ascent: jump off last platform")
	hold(1)
	if not await until(func() -> bool: return screen_rect().has_point(bite(hp5)) and cell().x >= 109.0, 60):
		return fail("ascent: approach hp5")
	if not await hook_onto(bite(hp5)):
		return false
	if not await until(func() -> bool: return cell().y <= -62.2 and cell().x <= 124.0 and player().velocity.x < -150.0, 300):
		return fail("ascent: swing over checkpoint 1")
	await let_go()
	release("move_up")
	if not await steer_to(121.5, -62.0, 119.5, 123.5, 180):
		return fail("ascent: land on checkpoint 1")
	return true


func play_rail(release_x := RAIL_RELEASE_X) -> bool:
	var rail := rail_near(Vector2(125, -63))
	if not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("rail: land on checkpoint")
	if not await stand_at(RAIL_LEDGE_X):
		return fail("rail: stand on checkpoint")
	await wait_for_camera()
	if not await hook_onto(strap(rail)):
		return false
	if not await until(func() -> bool: return cell().x >= release_x or not grappling_hook().is_hooked(), 600):
		return fail("rail: ride to release")
	if not grappling_hook().is_hooked():
		return fail("rail: lost hook early")
	await let_go()
	if not await until_landed(-36, 167.5, 174.0, 240):
		return fail("rail: land on checkpoint 2")
	return true


func play_summit(start_x := CHAIN_START_X) -> bool:
	return await play_tower() and await play_chimney() and await play_chains(start_x)


func play_tower() -> bool:
	var hp7 := point_near(Vector2(190, -41))
	var hp9 := point_near(Vector2(187, -57))
	var hp10 := point_near(Vector2(184, -74))
	var hp11 := point_near(Vector2(203, -46))
	var hp12 := point_near(Vector2(204, -77))
	if not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("summit: land on checkpoint 2")
	if not await stand_at(169.5):
		return fail("summit: stand on checkpoint 2")
	await wait_for_camera()
	if not await run_to(174.3, 1, 120):
		return fail("summit: run off checkpoint 2")
	hold(1)
	if not await until(func() -> bool: return cell().y >= -34.5, 45):
		return fail("summit: drop below checkpoint 2")
	if not await hook_onto(bite(hp7)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().x >= 195.0 and cell().y <= -36.5 and player().velocity.y < -120.0, 150):
		return fail("summit: swing under wall")
	await let_go()
	hold(0)
	if not await until(func() -> bool: return screen_rect().has_point(bite(hp11)) and absf(player().velocity.y) < 60.0, 60):
		return fail("summit: coast to hp11")
	if not await hook_onto(bite(hp11)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().y <= -49.0 and cell().x <= 207.0 and player().velocity.x < 0.0, 150):
		return fail("summit: swing over ledge -46")
	await let_go()
	if not await steer_to(204.0, -46.0, 202.5, 205.5, 120):
		return fail("summit: land on ledge -46")
	if not await stand_at(203.05):
		return fail("summit: stand on ledge -46")
	await wait_for_camera()
	if not await hook_onto(bite(hp9)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().x <= 184.0 and cell().y <= -60.0 and screen_rect().has_point(bite(hp10)), 150):
		return fail("summit: swing under hp9")
	hold(0)
	if not await hook_onto(bite(hp10)):
		return false
	hold(-1)
	if not await until(func() -> bool: return cell().y <= -72.5 and cell().x >= 186.0 and absf(player().velocity.y) < 70.0 and screen_rect().has_point(bite(hp12)), 150):
		return fail("summit: swing up hp10")
	hold(0)
	if not await hook_onto(bite(hp12)):
		return false
	hold(-1)
	if not await until(func() -> bool: return cell().x >= 202.0 and cell().x <= 204.2 and cell().y <= -74.5 and (cell().y <= -76.0 or player().is_on_wall_only()), 150):
		return fail("summit: enter chimney")
	await let_go()
	return true


func play_chimney() -> bool:
	hold(1)
	if not await until(func() -> bool: return player().is_on_wall_only(), 30):
		return fail("chimney: reach right wall")
	var last_away := 0
	for i in 360:
		if landed_on(-86.0, 200.5, 202.5) or landed_on(-86.0, 203.5, 206.5):
			break
		if cell().y <= -86.3 and not player().is_on_wall_only():
			steer(204.8)
			last_away = 0
			await step()
			release_jump_after_the_peak()
		elif player().is_on_wall_only():
			var away := roundi(player().get_wall_normal().x)
			if away == 0:
				away = -1 if cell().x > 203.0 else 1
			if away == last_away:
				hold(0)
				await step()
			press("move_up")
			hold(away)
			last_away = away
			await step()
		else:
			await step()
		if interrupted():
			return false
	hold(0)
	release("move_up")
	if landed_on(-86.0, 200.5, 202.5):
		if not await hop_to(204.8):
			return fail("chimney: hop across top")
	if not landed_on(-86.0, 203.5, 206.5):
		return fail("chimney: land at top")
	return true


func steer_landing(target: Vector2) -> void:
	var g := player().get_gravity().y * player().movement_data.gravity_scale
	var dy := (target.y - cell().y) * T
	var vy := player().velocity.y
	var disc := vy * vy + 2.0 * g * dy
	if disc < 0.0:
		hold(1)
		return
	var t_land := (-vy + sqrt(disc)) / g
	var pred_x := cell().x + player().velocity.x * t_land / T
	hold(1 if pred_x < target.x - 0.1 else (-1 if pred_x > target.x + 0.1 else 0))


func hop_onto_chain(target_fn: Callable, min_x: float, max_frames := 75) -> bool:
	hold(1)
	await jump()
	for i in max_frames:
		var target: Vector2 = target_fn.call()
		if i > 4:
			steer_landing(target)
		else:
			hold(1)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 6 and player().is_on_floor() and cell().x >= min_x:
			return true
	return false


func play_chains(start_x := CHAIN_START_X) -> bool:
	var c2: MasterChain = level.get_node("NotsolidChains/Chain2")
	var c1: MasterChain = level.get_node("SolidChains/Chain")
	if not await stand_at(start_x):
		return fail("chains: stand at chimney top")
	if not await hop_onto_chain(func() -> Vector2: return c2.segments.back().global_position / T, 210.0):
		return fail("chains: land on first chain")
	if not await hop_onto_chain(func() -> Vector2: return c1.segments[0].global_position / T, 219.0):
		return fail("chains: land on solid chain")
	hold(1)
	await jump()
	return await until(func() -> bool: return player().is_on_floor() and cell().x > 224.0, 150) or fail("chains: land on the bow")


func _x() -> float:
	return player().global_position.x / T


func _y() -> float:
	return player().global_position.y / T


func _lost() -> bool:
	return failure != "" or interrupted()


func _start_keys() -> void:
	_aim = Vector2.INF
	_next_aim = Vector2.INF
	_let_go_next = false
	_up_was_held = false


## one tick with these keys, a click asked for since the last one goes with it
func _tick(axis := 0, up := false) -> void:
	if _lost():
		return
	hold(axis)
	if up:
		press("move_up")
	else:
		release("move_up")
	if _next_aim != Vector2.INF:
		point_mouse_at(_next_aim)
		_click(true)
		_next_aim = Vector2.INF
	if _let_go_next and _aim == Vector2.INF and _mouse_down:
		_click(false)
	if _aim != Vector2.INF:
		if _mouse_down:
			_click(false)
			_next_aim = _aim
		else:
			point_mouse_at(_aim)
			_click(true)
	_aim = Vector2.INF
	_let_go_next = false
	_up_was_held = up
	await get_tree().physics_frame
	if tracing and Engine.get_physics_frames() % 3 == 0:
		print("TRACE f%d (%.1f, %.1f) v%s w%s f%s axis %d up %s" % [Engine.get_physics_frames(), _x(), _y(), player().velocity.round(), player().is_on_wall(), player().is_on_floor(), axis, up])
	if deaths > 0 and failure == "":
		fail("died")


## `axis` is a direction or gives one each tick
func _till(done: Callable, axis: Variant, why: String, limit := 240, up := false) -> void:
	for i in limit:
		if _lost() or done.call():
			return
		await _tick(axis.call() if axis is Callable else axis, up)
	if not _lost():
		fail(why)


func _wait_ticks(count: int, axis := 0) -> void:
	for i in count:
		await _tick(axis)


func _expect_row(row: float, why: String) -> void:
	if not _lost() and absf(_y() + 0.2 - row) > 0.7:
		fail("%s: not on row %d" % [why, row])


func _settle(x: float) -> void:
	await _till(func() -> bool: return player().is_on_floor(), 0, "settle")
	await _till(func() -> bool: return absf(_x() - x) < 0.35, func() -> int: return 1 if _x() < x else -1, "walk to %.1f" % x)
	await _till(func() -> bool: return absf(player().velocity.x) < 1.0, 0, "stop")


func _jump(axis := 0, held := 20) -> void:
	if _up_was_held:
		await _tick(axis)
	for i in held + 1:
		await _tick(axis, true)


func _land(x: float, limit := 200) -> void:
	var toward := func() -> int:
		var off := x * T - player().global_position.x - player().velocity.x * 0.25
		return 1 if off > 6.0 else (-1 if off < -6.0 else 0)
	await _till(func() -> bool: return player().is_on_floor(), toward, "land at %.1f" % x, limit)


## runs on to the edge, jumps and steers onto x
func _run_jump(edge: float, to: float, held := 20) -> void:
	var direction := 1 if edge > _x() else -1
	await _till(func() -> bool: return (_x() - edge) * direction >= 0.0, direction, "run to %.1f" % edge, 260)
	if not _lost() and not player().is_on_floor():
		fail("no floor to jump from")
	await _jump(direction, held)
	await _tick(direction)
	await _land(to)


## stands on a plank until it gives way
func _drop_through(x: float) -> void:
	await _settle(x)
	await _till(func() -> bool: return not player().is_on_floor(), 0, "plank", 300)
	await _till(func() -> bool: return player().is_on_floor(), 0, "fall through", 200)


func _ceiling_hook(x: int, y: int) -> Vector2:
	return Vector2(x * T + 16.0, y * T + 5.0)


func _wall_hook(x: int, y: int) -> Vector2:
	return Vector2(x * T + 11.0, y * T + 24.0)


func _fire(at: Vector2) -> void:
	if not _lost() and not screen_rect().has_point(at):
		fail("aimed off the screen at %s" % (at / T).snapped(Vector2(0.1, 0.1)))
	_aim = at


func _await_the_bite(why: String, axis := 0) -> void:
	for i in 50:
		await _tick(axis)
		if _lost() or grappling_hook().is_hooked():
			return
		if i > 2 and grappling_hook().get_anchor() == null:
			break
	if not _lost():
		fail("missed " + why)


func _grab(at: Vector2, why := "the hook") -> void:
	_fire(at)
	await _await_the_bite(why)


func _release() -> void:
	_let_go_next = true


func _rail(x: int, y: int) -> RailHook:
	return nearest("RailHook", Vector2(x + 0.5, y + 0.5)) as RailHook


func _carriage_x(rail: RailHook) -> float:
	return rail.carriage_position().x / T


## where to shoot so the hook meets a moving carriage
func _lead(rail: RailHook) -> Vector2:
	var from := player().global_position + MUZZLE
	var ticks_ahead := 0.0
	var bite_at := Vector2.ZERO
	for i in 6:
		var along := rail.travelled()
		if rail.mode == RailHook.Mode.CYCLE:
			along = rail.distance_at(rail.tick() + int(ticks_ahead))
		else:
			var speed: float = rail._ride_speed
			for n in int(ticks_ahead):
				var back := -minf(rail.return_speed, sqrt(2.0 * RailHook.RIDE_ACCEL * maxf(along, 0.0)))
				speed = move_toward(speed, back, RailHook.RIDE_ACCEL / 60.0)
				along = clampf(along + speed / 60.0, 0.0, rail.route_length())
		bite_at = rail.to_global(rail.point_at(along)) + STRAP
		ticks_ahead = from.distance_to(bite_at) / 800.0 * 60.0
	return bite_at


func _grab_rail(rail: RailHook) -> void:
	await _grab(_lead(rail), "the rail")


## waits until one of the carriages would be bitten where `likes` wants it
func _catch(rails: Array, likes: Callable, limit := 900) -> void:
	for i in limit:
		if _lost():
			return
		for rail: RailHook in rails:
			var bite_at := _lead(rail)
			if likes.call(bite_at / T) and screen_rect().has_point(bite_at) and bite_at.distance_to(player().global_position + MUZZLE) < HOOK_REACH:
				await _grab(bite_at, "a passing carriage")
				return
		await _tick()
	if not _lost():
		fail("no carriage came")


## true when the line from him to `at` passes every hole, a hole is (left cell, right cell, top row, bottom row)
func _threads(at: Vector2, holes: Array[Vector4i], margin: float) -> bool:
	var from := player().global_position + MUZZLE
	if (at.x - from.x) * (holes[0].x * T - from.x) <= 0.0:
		return false
	for hole in holes:
		for side: int in [hole.x, hole.y + 1]:
			var row := (from.y + (at.y - from.y) * (side * T - from.x) / (at.x - from.x)) / T
			if row <= hole.z + margin or row >= hole.w + 1 - margin:
				return false
	return true


func _another_in_the_line(rail: RailHook, at: Vector2) -> bool:
	var from := player().global_position + MUZZLE
	var line := PackedVector2Array([from, from + from.direction_to(at) * HOOK_REACH])
	for other: RailHook in all_of("RailHook"):
		var box := Rect2(other.carriage_position() + Vector2(-16, 10), Vector2(36, 13))
		var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		if other != rail and not Geometry2D.intersect_polyline_with_polygon(line, corners).is_empty():
			return true
	return false


func _shoot_through(rail: RailHook, holes: Array[Vector4i]) -> void:
	for i in 900:
		if _lost():
			return
		var at := _lead(rail)
		if absf(at.y - player().global_position.y) < 14.5 * T and _threads(at, holes, 0.45) and not _another_in_the_line(rail, at):
			await _grab(at, "the carriage behind the holes")
			return
		await _tick()
	if not _lost():
		fail("the carriage never showed")


## hooks on, sinks, passes under and lets the pull carry him up on the far side
func _swing_past(x: int, y: int) -> void:
	var at := _ceiling_hook(x, y)
	await _grab(at, "hook %d,%d" % [x, y])
	var through := func() -> bool:
		var velocity := player().velocity
		return (velocity.y < -40.0 and _x() - at.x / T > 4.0 and _y() < at.y / T + 10.0) \
				or (absf(velocity.x) + absf(velocity.y) < 25.0 and _y() < at.y / T + 4.0)
	await _till(through, 0, "swing %d,%d" % [x, y], 260)


## lets go before a beam, runs under it over its plank and catches the same tram again
func _dive(rail: RailHook, beam: int, direction: int, before: float, run_on: int, late := 0, width := 2) -> void:
	var lead_in := func() -> bool: return (_carriage_x(rail) - (beam if direction > 0 else beam + width)) * direction >= -before
	await _till(lead_in, 0, "to beam %d" % beam, 900)
	await _wait_ticks(late)
	_release()
	var far := beam + width + 0.3 if direction > 0 else beam - 0.3
	var passed := func() -> bool: return (_x() - far) * direction > 0.0 and (_carriage_x(rail) - far) * direction > -0.1
	await _till(passed, direction, "under beam %d" % beam, 120)
	for i in run_on:
		await _tick(direction if (_x() - far) * direction < 2.5 else 0)
	await _grab_rail(rail)


## the flag at the end of the leg, walked over to if the last landing missed it
func _reach_the_flag() -> bool:
	if failure != "":
		return false
	_release()
	await _tick()
	return await walk_to_the_checkpoint()


func _bow() -> void:
	await _till(func() -> bool: return _x() > 230.6, 1, "bow: edge")
	await _till(func() -> bool: return _y() > -80.3, func() -> int: return 1 if _x() < 237.5 else -1, "bow: fall to the step")
	await _grab(_ceiling_hook(232, -81), "bow: the hook under the step")
	await _till(func() -> bool: return _x() < 235.0, -1, "bow: swing back")
	_release()
	await _land(234.0)
	await _run_jump(236.8, 246.0)


func _storeys() -> void:
	await _run_jump(255.4, 263.5)
	await _drop_through(265.0)
	await _run_jump(269.4, 279.4)
	await _run_jump(278.6, 268.8)
	await _run_jump(259.4, 250.6)
	await _drop_through(249.0)
	await _run_jump(254.4, 261.4)
	await _settle(263.6)
	await _grab(_ceiling_hook(284, -45) - Vector2(8, 0), "storeys: the hook over the third deck")
	await _till(func() -> bool: return _x() > 280.5, 1, "storeys: swing over")
	_release()
	await _land(286.0)
	await _drop_through(286.0)
	await _settle(285.0)
	var lift := _rail(286, -31)
	await _grab(lift.carriage_position() + Vector2(2, 19), "storeys: the lift")
	await _till(func() -> bool: return _carriage_x(lift) > 302.0 and lift.carriage_position().y / T < -70.0, 0, "storeys: ride up", 1200)
	_release()
	await _land(304.0)


func _pier() -> void:
	await _settle(306.0)
	var tram := _rail(313, -76)
	await _grab(tram.carriage_position() + Vector2(2, 19), "pier: the tram")
	for beam: int in [332, 353, 374]:
		await _dive(tram, beam, 1, 3.2, 6)
	for beam: int in [367, 346, 325]:
		await _dive(tram, beam, -1, 2.6, 2)
	await _till(func() -> bool: return _carriage_x(tram) < 310.7, 0, "pier: ride home", 900)
	_release()
	await _land(308.0)
	for x: int in [333, 355, 377]:
		await _swing_past(x, -43)
	_release()
	await _land(388.0)


func _portholes() -> void:
	var holes: Array[Vector4i] = []
	for bulkhead: Vector2i in [Vector2i(410, -35), Vector2i(426, -41), Vector2i(442, -35), Vector2i(458, -46), Vector2i(474, -52)]:
		holes.append(Vector4i(bulkhead.x, bulkhead.x + 1, bulkhead.y, bulkhead.y + 3))
	await _settle(406.0)
	await _grab(_wall_hook(425, -34), "portholes: first wall hook")
	await _till(func() -> bool: return _x() > 422.0, 0, "portholes: first swing")
	_release()
	await _land(422.5)
	await _grab(_ceiling_hook(417, -44), "portholes: the ceiling hook")
	var second := _wall_hook(441, -39)
	for i in 200:
		if _lost() or _threads(second, [holes[1]], 0.6):
			break
		await _tick()
	await _grab(second, "portholes: second wall hook")
	await _till(func() -> bool: return _x() > 438.0, 0, "portholes: second swing")
	_release()
	await _land(438.5)
	await _settle(438.0)
	var eyes: Array[RailHook] = [_rail(451, -45), _rail(467, -40), _rail(483, -40)]
	for i in eyes.size():
		await _shoot_through(eyes[i], [holes[i + 2]])
		await _till(func() -> bool: return _x() > 449.0 + 16.0 * i, 0, "portholes: to carriage %d" % i, 200)
	await _till(func() -> bool: return _y() > -38.5 and player().velocity.y > -20.0, 0, "portholes: ride down", 300)
	await _wait_ticks(28)
	_release()
	await _land(487.5)


func _planks() -> void:
	for bay: int in [507, 529, 551, 573]:
		await _run_jump(bay - 0.1, bay + 11.5, 23)
	await _settle(598.0)
	var tram := _rail(599, -42)
	await _grab(tram.carriage_position() + Vector2(2, 19), "planks: the tram")
	for beam: int in [577, 555, 533, 511]:
		await _dive(tram, beam, -1, 4.2, 3, 5)
	await _till(func() -> bool: return _y() < -59.6 and _x() > 508.0, 0, "planks: up the shaft", 600)
	await _wait_ticks(16)
	_release()
	await _land(509.0)


func _hold_on() -> void:
	await _settle(512.5)
	var tram := _rail(515, -70)
	await _grab_rail(tram)
	await _till(func() -> bool: return _x() > 541.3, 0, "hold on: over the wall", 400)
	await _wait_ticks(14)
	_release()
	await _till(func() -> bool: return player().is_on_floor(), 1, "hold on: down", 200)
	await _till(func() -> bool: return _x() > 574.6, 1, "hold on: through the door", 120)
	await _settle(575.3)
	await _catch([tram], func(at: Vector2) -> bool: return at.x > 576.0, 200)
	await _till(func() -> bool: return _x() > 593.0 and _carriage_x(tram) > 595.0, 0, "hold on: ride", 300)
	await _wait_ticks(36)
	_release()
	await _land(600.0)


## lets the spring throw him once the plank over it is gone
func _spring(axis: int, why: String) -> void:
	await _till(func() -> bool: return player().velocity.y < -400.0, axis, why + ": spring", 260)


func _relay() -> void:
	await _settle(598.0)
	for row: float in [-50.0, -39.0, -27.0]:
		await _till(func() -> bool: return _y() > row - 0.5, 1, "relay: stairs", 250)
	await _settle(652.4)
	var first := _rail(657, -36)
	var second := _rail(699, -36)
	var carriage := _rail(780, -36)
	var last := _rail(820, -36)
	await _grab(first.carriage_position() + Vector2(2, 19), "relay: first tram")
	await _till(func() -> bool: return _carriage_x(first) > 680.7, 0, "relay: first ride", 700)
	_release()
	await _land(681.8)
	await _spring(1, "relay 1")
	await _till(func() -> bool: return _x() > 687.5, 1, "relay 1: over", 120)
	await _wait_ticks(8)
	await _grab(second.carriage_position() + Vector2(2, 19), "relay: second tram")
	await _wait_ticks(14)
	await _till(func() -> bool: return _carriage_x(second) > 722.7, 0, "relay: second ride", 700)
	_release()
	await _land(724.4)
	await _settle(724.4)
	await _spring(0, "relay 2")
	await _till(func() -> bool: return _y() < -39.3, 1, "relay 2: up", 60)
	await _land(727.5)
	_expect_row(-39.0, "relay 2: wall top")
	await _settle(728.2)
	await _grab(_ceiling_hook(747, -49), "relay: the hook")
	await _wait_ticks(14)
	await _till(func() -> bool: return _x() > 747.5, 0, "relay: swing", 200)
	_release()
	await _till(func() -> bool: return player().is_on_floor(), 1, "relay 3: far side", 120)
	await _settle(763.0)
	var seen := [_carriage_x(carriage)]
	var coming := func() -> bool:
		var x := _carriage_x(carriage)
		var leftward: bool = x < seen[0]
		seen[0] = x
		return leftward and x < 799.0 and x > 796.0
	await _till(coming, 0, "relay: the moving carriage", 700)
	await _spring(1, "relay 3")
	await _till(func() -> bool: return _x() > 770.5, 1, "relay 3: over", 120)
	await _wait_ticks(4)
	await _grab_rail(carriage)
	await _wait_ticks(14)
	await _till(func() -> bool: return _carriage_x(carriage) > 803.7, 0, "relay: ride the carriage", 700)
	_release()
	await _land(804.8)
	await _spring(1, "relay 4")
	await _till(func() -> bool: return _x() > 810.5, 1, "relay 4: over", 120)
	await _wait_ticks(8)
	await _grab(last.carriage_position() + Vector2(2, 19), "relay: last tram")
	await _wait_ticks(14)
	await _till(func() -> bool: return _carriage_x(last) > 842.5, 0, "relay: last ride", 700)
	_release()
	await _land(844.8)
	await _spring(1, "relay 5")
	await _till(func() -> bool: return player().is_on_floor() and _x() > 848.0, 1, "relay 5: tower ledge", 120)
	await _settle(849.6)
	await _jump(1)
	await _land(852.4)
	await _spring(0, "tower 1")
	await _wait_ticks(4)
	await _land(843.5)
	_expect_row(-48.0, "tower 1")
	await _settle(839.4)
	await _jump(-1)
	await _land(836.4)
	await _spring(0, "tower 2")
	await _wait_ticks(6)
	await _land(828.0)
	_expect_row(-59.0, "tower 2")


func _gallery() -> void:
	await _settle(829.0)
	# left end, row, cells, take-off cells past the last left end, ticks of jump key
	var jumps := [
		[810, -59, 6, 1.7, 12], [797, -59, 6, 1.7, 12], [784, -61, 5, 1.7, 16], [772, -64, 5, 1.7, 16],
		[758, -61, 5, 0.7, 16], [743, -59, 7, 1.7, 12], [731, -59, 4, 0.7, 16], [719, -62, 5, 1.7, 16],
		[707, -59, 4, 1.7, 12], [695, -62, 5, 1.7, 16], [682, -59, 4, 1.7, 12], [671, -61, 3, 1.7, 16],
		[659, -59, 4, 1.7, 12], [638, -56, 13, 1.7, 12],
	]
	var from := 823.0
	for jump_to: Array in jumps:
		await _run_jump(from + jump_to[3], jump_to[0] + jump_to[2] * 0.5, jump_to[4])
		_expect_row(jump_to[1], "gallery at %d" % jump_to[0])
		from = jump_to[0]


func _paternoster() -> Array:
	return all_of("RailHook").filter(func(rail: RailHook) -> bool: return absf(rail.global_position.x / T - 621.0) < 10.0)


## stands at x, catches a carriage of the left lane between the two rows and rides it over `top`
func _lift(x: float, low: float, high: float, top: float, off: float) -> void:
	await _settle(x)
	await _catch(_paternoster(), func(at: Vector2) -> bool: return at.x < 616.0 and at.y > high and at.y < low, 500)
	await _till(func() -> bool: return _y() < top and absf(player().velocity.x) < 60.0 and _x() > 613.0 and _x() < 615.1, 0, "paternoster: up", 500)
	_release()
	await _land(off)


func _kick(toward: int) -> void:
	await _till(func() -> bool: return player().is_on_wall() and signf(player().get_wall_normal().x) == -toward, toward, "paternoster: wall", 60, true)
	await _tick(0, true)
	await _tick(-toward, true)


func _paternoster_low() -> void:
	await _settle(643.0)
	await _settle(627.0)
	await _lift(615.0, -58.0, -68.0, -74.7, 617.0)
	_expect_row(-73.0, "paternoster: first plank")
	await _settle(621.6)
	await _jump(0, 10)
	await _kick(-1)
	await _kick(1)
	await _till(func() -> bool: return _y() < -79.2, -1, "paternoster: first gap", 30, true)
	await _land(618.6)
	_expect_row(-79.0, "paternoster: first floor")
	await _lift(612.0, -84.0, -95.0, -96.7, 617.0)
	_expect_row(-93.0, "paternoster: second plank")
	await _run_jump(623.6, 632.0)
	_expect_row(-95.0, "paternoster: side plank")
	await _settle(634.0)
	await _jump(0, 10)
	await _kick(-1)
	await _kick(1)
	await _till(func() -> bool: return _y() < -101.2, -1, "paternoster: second gap", 40, true)
	await _land(630.5)
	await _land(621.0)
	_expect_row(-101.0, "paternoster: second floor")
	await _settle(609.5)


func _paternoster_high() -> void:
	await _lift(617.0, -125.0, -135.0, -136.7, 611.5)
	_expect_row(-134.0, "paternoster: third plank")
	await _settle(610.0)
	await _jump(-1, 14)
	await _kick(-1)
	await _kick(1)
	await _kick(-1)
	await _till(func() -> bool: return _y() < -141.2, 1, "paternoster: third gap", 40, true)
	await _land(613.0)
	_expect_row(-141.0, "paternoster: third floor")
	await _settle(616.0)
	await _catch(_paternoster(), func(at: Vector2) -> bool: return at.x < 616.0 and at.y > -152.0 and at.y < -144.0, 500)
	await _till(func() -> bool: return _x() < 615.3 and _y() < -152.4, 0, "paternoster: to the top door", 300)
	_release()
	await _land(606.0)
	_expect_row(-149.0, "paternoster: top door")


func _shutters() -> void:
	await _settle(598.0)
	# left cell of each gap, whether the post before it has a high plank
	var gaps := [584, 559, 537, 512, 487, 465]
	var high := [true, false, true, true, false, true]
	for i in gaps.size():
		var gap: int = gaps[i]
		await _run_jump(gap + 10.3, gap - 1.0, 23)
		_expect_row(-101.0, "shutters: post %d" % i)
		if high[i]:
			await _jump(-1, 16)
			await _land(gap - 5.0)
			_expect_row(-104.0, "shutters: step")
			await _settle(gap - 6.0)
			await _jump(-1, 20)
			await _land(gap - 8.6)
			_expect_row(-108.0, "shutters: high plank")
			await _jump(1, 2)
			await _land(gap - 5.0)
			_expect_row(-104.0, "shutters: step again")
			await _till(func() -> bool: return _x() < gap - 9.0, -1, "shutters: off the step")
			await _till(func() -> bool: return player().is_on_floor(), -1, "shutters: floor")
			_expect_row(-101.0, "shutters: left end")
	await _settle(447.0)
	var tram := _rail(445, -111)
	await _grab(tram.carriage_position() + Vector2(2, 19), "shutters: the tram home")
	var late := [4, 5, 5, 5, 4, 4]
	for i in gaps.size():
		await _dive(tram, gaps[gaps.size() - 1 - i] + 4, 1, 4.2, 3, late[i])
	await _till(func() -> bool: return _x() > 600.0 and _y() < -126.0, 0, "shutters: up", 600)
	await _wait_ticks(16)
	_release()
	await _land(603.0)


## hooks on and lets go `past` cells beyond the ring, leftwards
func _ring(x: int, y: int, past: float) -> void:
	var at := _ceiling_hook(x, y)
	await _grab(at, "shrouds: ring %d" % x)
	await _till(func() -> bool: return at.x / T - _x() > past, 0, "shrouds: past ring %d" % x, 170)
	_release()


func _shrouds() -> void:
	await _settle(593.6)
	await _ring(573, -162, 1.0)
	await _land(558.5)
	_expect_row(-149.0, "shrouds: first plank")
	await _settle(556.6)
	await _ring(536, -162, 1.0)
	await _land(521.5)
	_expect_row(-149.0, "shrouds: second plank")
	await _settle(521.0)
	await _till(func() -> bool: return not player().is_on_floor(), 0, "shrouds: the plank goes", 200)
	await _wait_ticks(28)
	await _ring(515, -147, 2.5)
	await _tick(-1)
	var third := _ceiling_hook(505, -152)
	await _till(func() -> bool: return screen_rect().has_point(third), -1, "shrouds: ring 505 comes into view", 40)
	await _grab(third, "shrouds: ring 505")
	await _till(func() -> bool: return _y() + 0.2 < -144.4 and third.x / T - _x() > 1.0, 0, "shrouds: swing over the third plank", 240)
	_release()
	await _land(501.5)
	_expect_row(-144.0, "shrouds: third plank")
	await _settle(499.6)
	await _ring(479, -157, 0.0)
	await _land(464.0)
	_expect_row(-149.0, "shrouds: the end")


func _three_trams() -> void:
	await _settle(460.0)
	# home of the tram, its way, end of its rail, ledge after it, then per block: left cell, width, cells before it to let go, ticks later
	var trams := [
		[Vector2i(454, -161), -1, 262.0, 266.0, [[431, 3, 7, 14], [404, 4, 7, 16], [378, 3, 7, 13], [351, 5, 7, 17], [323, 4, 7, 16], [295, 5, 7, 17]]],
		[Vector2i(271, -131), 1, 424.0, 419.0, [[287, 4, 7, 15], [312], [340], [385, 5, 7, 17]]],
		[Vector2i(414, -103), -1, 240.0, 0.0, [[388, 7, 10, 17], [352, 8, 10, 16], [316, 9, 10, 17], [276, 9, 10, 18]]],
	]
	for ride: Array in trams:
		var home: Vector2i = ride[0]
		var tram := _rail(home.x, home.y)
		await _grab(tram.carriage_position() + Vector2(2, 19), "trams: tram %d" % home.y)
		for block: Array in ride[4]:
			# a wall has no way under it, he hangs on and it throws him over
			if block.size() == 1:
				await _till(func() -> bool: return _x() > block[0] + 3.5, 0, "trams: over the wall %d" % block[0], 600)
				_release()
				await _till(func() -> bool: return player().is_on_floor(), 0, "trams: behind the wall %d" % block[0], 200)
				await _catch([tram], func(at: Vector2) -> bool: return at.x > _x() and at.x < _x() + 13.0, 300)
			else:
				await _dive(tram, block[0], ride[1], block[2], 2, block[3], block[1])
			await _wait_ticks(20)
		await _till(func() -> bool: return absf(_carriage_x(tram) - ride[2]) < 1.0, 0, "trams: end of the rail", 600)
		await _wait_ticks(12)
		_release()
		if ride[3] > 0.0:
			await _till(func() -> bool: return player().is_on_floor(), 0, "trams: the ledge", 200)
			await _settle(ride[3])
	await _land(240.5)
	# he hops into the ring, from the floor he only brushes its rim
	await _till(func() -> bool: return _x() <= 239.5, -1, "trams: run at the ring")
	await _jump(-1, 20)
