extends LevelRoute
## What Level 15 asks over and over: the recall, crushers on a beat and hops onto turning cogs.


const ROPE_SYNC := 90
const KEYS := {"R": "move_right", "L": "move_left", "J": "move_up", "N": "move_down", "D": "dash", "S": "slam", "C": "recall"}
## rail saws that run round a closed way: its corners, the blades on it and their cells a second
const LOOPS := {
	&"chain": {"corners": [Vector2(394, 20), Vector2(352, 20), Vector2(352, 44), Vector2(339, 44), Vector2(339, 9), Vector2(394, 9)],
			"blades": 18, "speed": 10.0},
	&"tunnels": {"corners": [Vector2(556, 26), Vector2(524, 26), Vector2(524, 16), Vector2(551, 16), Vector2(551, 8),
			Vector2(521, 8), Vector2(521, 1), Vector2(556, 1)], "blades": 6, "speed": 9.6667},
}

var _held := {}
var _loop: Dictionary
var _zig_ticks := 0
var _zig_way := ""


func recall() -> void:
	press(AbilityInputs.RECALL)
	await step()
	release(AbilityInputs.RECALL)


func recalled() -> bool:
	var blink := func() -> bool: return player().fsm.current_state.state_name == &"RECALL"
	if not await until(blink, 6):
		return fail("the recall did not start")
	return await until(func() -> bool: return not blink.call(), 30)


## runs to the plate, waits `dwell` ticks, snaps back and runs on to `past_x`
func play_vault(plate_x: float, past_x: float, dwell := 0, lag := 0) -> bool:
	if not await run_to(plate_x, signi(roundi(plate_x - cell().x))):
		return false
	await wait(dwell)
	await recall()
	if not await recalled():
		return false
	await wait(lag)
	return await run_to(past_x, 1)


func lifting(crusher: Crusher) -> bool:
	return crusher.state == Crusher.State.RETURN and crusher.travel < crusher.max_travel - 36.0


func clear_of(crusher: Crusher, margin := 85) -> bool:
	if lifting(crusher):
		return true
	var total := crusher.period_ticks()
	var at := (crusher.tick_count() + roundi(crusher.phase * total)) % total
	var until_warn := (total - crusher.warn_ticks() - at + total) % total
	return crusher.state == Crusher.State.IDLE and until_warn >= margin


func after_lift(crusher: Crusher, delay := 0, stay_near := 0.0) -> bool:
	for i in 400:
		if lifting(crusher) and (stay_near == 0.0 or absf(cell().x - stay_near) < 1.0):
			break
		if stay_near > 0.0:
			steer(stay_near)
		await step()
		if interrupted():
			return false
	hold(0)
	await wait(delay)
	return lifting(crusher) or fail("the crusher at %.0f lifts" % (crusher.global_position.x / T))


## stops at wait_x until the crusher lifts, then runs under it to beyond_x
func pass_under(crusher: Crusher, wait_x: float, beyond_x: float, delay := 0) -> bool:
	var direction := signi(roundi(beyond_x - wait_x))
	if not await run_to(wait_x, direction):
		return false
	await stop()
	if not await until(lifting.bind(crusher), 400):
		return fail("the crusher at %.0f lifts (%d)" % [crusher.global_position.x / T, crusher.state])
	await wait(delay)
	return await run_to(beyond_x, direction)


## waits until the cog's first platform or spoke is within half a tick of `degrees`
func wait_for_angle(cog: Cog, degrees: float, max_frames := 900) -> bool:
	var half_step := absf(cog.deg_per_s) / Engine.physics_ticks_per_second / 2.0
	return await until(func() -> bool: return absf(wrapf(rad_to_deg(cog.angle()) - degrees, -180.0, 180.0)) <= half_step, max_frames) \
			or fail("the cog never came round to %.0f" % degrees)


## jumps off and steers toward the platform of `cog` (the landing's middle when null) nearest to the player until standing again inside min_x..max_x
func leap(cog: Cog, min_x: float, max_x: float, dash_at_the_peak := false, gliding := false, dash_delay := 0) -> bool:
	var since_peak := -1
	if dash_at_the_peak:
		await until(func() -> bool: return player().abilities.is_dash_charged(), 120)
	hold(1)
	await jump()
	for i in 240:
		if gliding and cell().x < min_x - 0.5:
			hold(1)
		else:
			steer(_aim(cog, min_x, max_x))
		if dash_at_the_peak and since_peak < 0 and player().velocity.y > -10.0:
			since_peak = 0
		if since_peak >= 0:
			if since_peak == dash_delay:
				dash_at_the_peak = false
				press("dash")
			since_peak += 1
		await step()
		release("dash")
		if not gliding:
			release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	release("move_up")
	return (cell().x >= min_x and cell().x <= max_x) or fail("the leap missed")


## jumps off the floor onto a platform of the cog and stays riding it
func board(cog: Cog) -> bool:
	var floor_y := player().global_position.y
	hold(1)
	await jump()
	for i in 120:
		steer(_aim(cog, 0.0, 0.0))
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	return player().global_position.y < floor_y - 16.0 or fail("the platform was missed")


## the x to steer for: the platform nearest the player, or the middle of the landing when there is no cog
func _aim(cog: Cog, min_x: float, max_x: float) -> float:
	if cog == null:
		return (min_x + max_x) / 2.0
	if not cog.ferris:
		return cog.global_position.x / T
	var best := Vector2.INF
	for index in cog.platforms:
		var spot := cog.global_position + cog.platform_position(index)
		if spot.distance_to(player().global_position) < best.distance_to(player().global_position):
			best = spot
	return best.x / T


func run_on_to_the_exit() -> bool:
	hold(1)
	return await until(func() -> bool: return level.is_completed(), 300)


func wheel_spot(cog: Cog, index: int) -> Vector2:
	return (cog.global_position + cog.platform_position(index)) / T


## the platform of the cog the player rides or is nearest to
func carrier(cog: Cog) -> int:
	var best := 0
	for index in cog.platforms:
		if wheel_spot(cog, index).distance_to(player().global_position / T) < wheel_spot(cog, best).distance_to(player().global_position / T):
			best = index
	return best


## waits until a platform of the cog is inside the box (cells, relative to the cog's centre)
func wait_for_spot(cog: Cog, box: Rect2, max_frames := 900) -> bool:
	var inside := func() -> bool:
		for index in cog.platforms:
			if box.has_point(wheel_spot(cog, index) - cog.global_position / T):
				return true
		return false
	return await until(inside, max_frames) or fail("no platform ever came to %s, cog at %s, platform %s" % [box, cog.global_position / T, wheel_spot(cog, 0)])


## waits while riding until the carrying platform is inside the box
func ride_until(cog: Cog, box: Rect2, max_frames := 900) -> bool:
	var inside := func() -> bool:
		return box.has_point(wheel_spot(cog, carrier(cog)) - cog.global_position / T)
	return await until(inside, max_frames) or fail("the ride never came to %s" % box)


func slam_down() -> void:
	press("slam")
	await step()
	release("slam")


## stands on the trapdoor's middle, leaps and slams through it into the chamber below
func slam_through(cell_x: float, clapper: Pendulum = null) -> bool:
	if not await stand_at(cell_x):
		return fail("stand over the trapdoor at %.1f" % cell_x)
	var top := player().global_position.y
	await jump()
	await until(func() -> bool: return player().velocity.y >= 0.0, 60)
	await slam_down()
	var landed := func() -> bool: return player().is_on_floor() and player().global_position.y > top + 80.0
	return await until(landed, 240) or fail("the slam did not break through at %.1f" % cell_x)


## waits for the clapper's ball to hang out at the landing's side, `delay` ticks after it gets there
func wait_for_clapper(clapper: Pendulum, side: int, delay := 0) -> bool:
	var out := func() -> bool: return (clapper.ball_position().x - clapper.global_position.x) * side > 65.0
	await until(func() -> bool: return not out.call(), 240)
	if not await until(out, 240):
		return fail("the clapper never swung to the %d side" % side)
	await wait(delay)
	return true


## the bell floors: above each trapdoor, wait for the chamber's clapper, then slam through
func play_bell_floors(delay := 65) -> bool:
	var origin := 216.0
	if not await run_to(origin + 1.5, 1) or not await until(func() -> bool: return player().is_on_floor() and cell().y > 30.0, 120):
		return fail("drop onto the first floor")
	for i in 5:
		var left := i % 2 == 0
		var trap_x := origin + (4.5 if left else 16.5)
		var clapper: Pendulum = nearest("Pendulum", Vector2(origin + (6.5 if left else 14.5), 38.0 + 9.0 * i))
		if not await stand_at(trap_x) or not await wait_for_clapper(clapper, 1 if left else -1, delay):
			return false
		if not await slam_through(trap_x, clapper):
			return false
		if i == 4:
			return await run_to(origin + 27.0, 1)
		if not await run_to(origin + (16.5 if left else 4.5), 1 if left else -1):
			return false
	return true


func swing_angle(rope: Rope) -> float:
	var offset := Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## pumps from the rope's end and lets go moving forward once the swing passes release_deg and `ready` is true
func swing_off(rope: Rope, release_deg: float, pace := Callable(), turns := 2) -> bool:
	if not await climb(rope, rope.max_held_length()):
		return fail("climbing to the end of the rope")
	if pace.is_valid():
		await pace.call()
	var counted := 0
	var last_way := 0
	var previous := INF
	for i in 900:
		var way := signi(roundi(player().velocity.x / 5.0))
		if way != 0:
			counted += 1 if last_way != 0 and way != last_way else 0
			last_way = way
		hold(way if way != 0 else 1)
		var angle := swing_angle(rope)
		if counted >= turns and way == 1 and previous < release_deg and angle >= release_deg:
			await jump_off_rope(1)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return fail("the swing never reached %.0f degrees" % release_deg)


func play_ropes(releases: Array, shift := 0.0, gated := true) -> bool:
	var ropes := all_of("Rope")
	ropes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	var first: Rope = ropes[0]
	if not await run_to(first.global_position.x / T - 3.0, 1):
		return false
	hold(1)
	await jump()
	if not await grab(first):
		return fail("missed the first rope")
	for i in ropes.size():
		var rope: Rope = ropes[i]
		var release: Vector2 = releases[i]
		var crusher := _crusher_after(rope)
		var pace := Callable()
		if gated and crusher != null:
			pace = sync_to_slam.bind(crusher, ROPE_SYNC + roundi(shift) * 15)
		if not await swing_off(rope, release.x, pace):
			return false
		if release.y >= 0.0:
			await wait(roundi(release.y))
			press("dash")
			await step()
			release("dash")
		if i + 1 < ropes.size():
			await until(func() -> bool: return not rope.is_in_reach(player()), 60)
			if not await grab(ropes[i + 1]):
				return fail("missed rope %d" % (i + 2))
	var landed := await until(func() -> bool: return player().is_on_floor() or deaths > 0, 200)
	return landed


func sync_to_slam(crusher: Crusher, delay: int) -> void:
	await until(func() -> bool: return crusher.state != Crusher.State.SLAM, 200)
	await until(func() -> bool: return crusher.state == Crusher.State.SLAM, 400)
	await wait(maxi(delay, 0))


func _crusher_after(rope: Rope) -> Crusher:
	var nearest_crusher: Crusher = null
	for crusher: Crusher in all_of("Crusher"):
		var gap := absf(crusher.global_position.x - rope.global_position.x)
		if gap < 9.0 * T and (nearest_crusher == null or gap < absf(nearest_crusher.global_position.x - rope.global_position.x)):
			nearest_crusher = crusher
	return nearest_crusher


func play_islands(delay: int, glide_ticks := 0) -> bool:
	var hops := [[Vector2(332, 51), 320.5, 325.2, 338.0, 343.9], [Vector2(349, 51), 339.0, 342.2, 354.0, 359.9], [Vector2(365, 51), 355.0, 358.2, 370.0, 375.9], [Vector2(382, 51), 371.0, 374.2, 389.0, 391.8], [Vector2(401, 51), 390.0, 391.2, 412.0, 423.9]]
	for i in hops.size():
		var hop: Array = hops[i]
		var pendulum: Pendulum = nearest("Pendulum", hop[0])
		var last := [0.0]
		var swung_in := func() -> bool:
			var offset := pendulum.ball_position().x - pendulum.global_position.x
			var crossed: bool = last[0] >= 130.0 and offset < 130.0
			last[0] = offset
			return crossed
		if not await stand_at(hop[1]) or not await until(swung_in, 400):
			return fail("the clapper never swings out")
		await wait(delay)
		if not await run_to(hop[2], 1):
			return false
		var gliding := i == hops.size() - 1
		if not await leap(null, hop[3], hop[4], true, gliding, glide_ticks if gliding else 0):
			return false
		hold(0)
	return true


func play_striking_hour(hall_delays: Array[int] = [0, 0, 0], bay_delay := 0, dwell := 0, lag := 0) -> bool:
	var xs: Array[float] = [432.0, 451.0, 470.0]
	for i in xs.size():
		var first: Crusher = nearest("Crusher", Vector2(xs[i] + 1.0, 75))
		var second: Crusher = nearest("Crusher", Vector2(xs[i] + 8.0, 75))
		if not await pass_under(first, xs[i] - 2.5, xs[i] + 4.5, hall_delays[i]):
			return fail("hall pair %d" % i)
		if not await run_to(xs[i] + 11.0, 1):
			return fail("hall floor %d" % i)
	if not await run_to(485.5, 1):
		return fail("the pit before the bay")
	var pair: Crusher = nearest("Crusher", Vector2(483, 85))
	if not await pass_under(pair, 486.0, 480.0, bay_delay):
		return fail("bay pair")
	return await play_vault(458.5, 489.0, dwell, lag) or fail("the gate closed first")


func wait_for_saw_top(saw: RailSaw, max_frames := 900) -> bool:
	var top := saw.global_position.y + 2.0
	await until(func() -> bool: return saw.blade_position().y > top + 24.0, max_frames)
	return await until(func() -> bool: return saw.blade_position().y <= top, max_frames) or fail("the saw never reached the top")


## launches from `launch_x` once the saw at (saw_x, saw_row) is at the top, `delay` ticks later, and glides to the landing
func nave_glide(launch_x: float, saw: RailSaw, delay: int, landing_min: float, landing_max: float) -> bool:
	return await stand_at(launch_x) \
			and await wait_for_saw_top(saw) \
			and await _delayed_leap(delay, landing_min, landing_max)


func _delayed_leap(delay: int, landing_min: float, landing_max: float) -> bool:
	await wait(delay)
	return await leap(null, landing_min, landing_max, false, true)


## A room on its beat: "keys | condition | most ticks" steps apart by ";", played from `at` once the clock shows `beat` of `cycle`.
func play_room(at: Vector2, beat: int, script: String, cycle := 180, loop := &"") -> bool:
	_loop = LOOPS.get(loop, {})
	var done := await _join(at.x, beat, cycle)
	var steps := script.replace("\n", "").split(";", false)
	for i in steps.size():
		if not done or level.is_completed():
			break
		var fields := steps[i].split("|")
		var most := int(fields[2]) if fields.size() > 2 else 240
		done = await _play_step(fields[0].strip_edges(), fields[1].strip_edges(), most) or level.is_completed()
		if not done:
			fail("%s, step %d of the room %s" % [failure, i, at])
	for action: String in _held.keys():
		_key(action, false)
	return done


func _join(cell_x: float, beat: int, cycle: int) -> bool:
	await until(func() -> bool: return player().is_on_floor(), 200)
	if absf(cell_x - _feet().x) >= 0.35:
		await stand_at(cell_x, 90)
		hold(0)
	for i in cycle + 5:
		if _beat() % cycle == beat:
			break
		await step()
	return not interrupted() or fail("lost on the way to the room at %.0f" % cell_x)


func _play_step(keys: String, condition: String, most: int) -> bool:
	for key: String in KEYS:
		_key(KEYS[key], key in keys)
	_zig_way = "move_left" if "L" in keys else "move_right"
	_zig_ticks = 0
	for t in range(1, most + 1):
		_play_reflexes(keys)
		await step()
		if interrupted():
			return fail("died")
		if _holds(condition, t):
			return true
	return fail("timed out")


## the keys a step leaves to the eyes: Z climbs from wall to wall, Q jumps off a wall met on the ground,
## H jumps a blade close behind, F and A walk only while the blade or the hand ahead is far enough
func _play_reflexes(keys: String) -> void:
	var way := "move_left" if "L" in keys else "move_right"
	if "Z" in keys:
		_zigzag()
	if "H" in keys:
		_key("move_up", _gaps().y < 4.8)
	if "Q" in keys:
		_zig_ticks += 1
		if player().is_on_floor() and player().is_on_wall() and _zig_ticks > 3:
			_key("move_up", true)
			_zig_ticks = -16
		elif _zig_ticks == 0:
			_key("move_up", false)
	if "A" in keys and (_hand() < 32.0 or _hand() > 38.0):
		_key(way, _hand() > 38.0)
	if "F" in keys and (_gaps().y < 3.4 or _gaps().y > 4.2):
		_key(way, _gaps().y > 4.2)


func _zigzag() -> void:
	var other := "move_left" if _zig_way == "move_right" else "move_right"
	_zig_ticks += 1
	if _zig_ticks == 1:
		release("move_up")
	elif player().is_on_wall() and _zig_ticks > 6:
		if not player().is_on_floor():
			release(_zig_way)
			press(other)
			_zig_way = other
		press("move_up")
		_zig_ticks = -14 if player().is_on_floor() else -9
	for action: String in ["move_left", "move_right", "move_up"]:
		_held[action] = true


func _key(action: String, down: bool) -> void:
	if down and not _held.has(action):
		press(action)
		_held[action] = true
	elif not down and _held.has(action):
		release(action)
		_held.erase(action)


func _holds(condition: String, t: int) -> bool:
	for token in condition.split(" ", false):
		if not _is_true(token, t):
			return false
	return true


## g, air and fall are his own state, tN ticks into the step, bN the tick of the beat, the rest compare a reading
func _is_true(token: String, t: int) -> bool:
	match token:
		"g":
			return player().is_on_floor()
		"air":
			return not player().is_on_floor()
		"fall":
			return player().velocity.y >= 0.0
	if token.begins_with("t"):
		return t >= int(token.substr(1))
	if token.begins_with("b"):
		return _beat() % 180 == int(token.substr(1))
	var more := ">" in token
	var parts := token.split(">" if more else "<")
	var value := _reading(parts[0])
	return value > float(parts[1]) if more else value < float(parts[1])


func _reading(of: String) -> float:
	match of:
		"x":
			return _feet().x
		"y":
			return _feet().y
		"ha":
			return _hand()
		"pb":
			return _gaps().x
		"pa":
			return _gaps().y
		"rl":
			return fposmod(394.5 - _beat() / 6.0 - _feet().x, 10.0)
	push_error("unknown reading %s" % of)
	return 0.0


## where the rooms were measured from, a little under cell()
func _feet() -> Vector2:
	return (player().global_position + Vector2(0.0, 4.0)) / T


## ticks the traps have run since the level started or he last died, any cog counts them
func _beat() -> int:
	return int(nearest("Cog", _feet()).get("_ticks"))


## degrees to the next hand of the dial ahead of him
func _hand() -> float:
	var from_pivot := _feet() - Vector2(576.5, 19.0)
	return fposmod(0.5 * _beat() - rad_to_deg(atan2(from_pivot.x, from_pivot.y)), 90.0)


## cells along the loop to the blade behind him and to the one ahead
func _gaps() -> Vector2:
	var corners: Array = _loop["corners"]
	var chest := _feet() - Vector2(0.0, 1.0)
	var best := INF
	var at := 0.0
	var length := 0.0
	for i in corners.size():
		var from: Vector2 = corners[i] + Vector2(0.5, 0.5)
		var to: Vector2 = corners[(i + 1) % corners.size()] + Vector2(0.5, 0.5)
		var near := Geometry2D.get_closest_point_to_segment(chest, from, to)
		if near.distance_to(chest) < best:
			best = near.distance_to(chest)
			at = length + from.distance_to(near)
		length += from.distance_to(to)
	var pitch: float = length / _loop["blades"]
	var behind := fposmod(at - _loop["speed"] * _beat() / 60.0, pitch)
	return Vector2(behind, pitch - behind)
