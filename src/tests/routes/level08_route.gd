extends LevelRoute
## Level 8 "Hoist"

const START_TICKS := 240
const CRANE_CRATE := Vector2(125, 52)
const CRANE_SHELF := 53.0
const CRANE_SHOT_DELAY := 4
const LIFT_SAW_FRAC := 0.0
const THROW_FRAC := 0.7
const BREAKOUT_TICKS := 95
const BREAKOUT_SHOT_VY := -100.0
const SURFACE := -33.0
const RELAY_SAW_LEAD := 15.0
const LAST_LINE_TICKS := 165


func _init() -> void:
	super("res://levels/level08/Level08.tscn")
	leg("first car", _first_car)
	leg("changeover", _changeover, Vector2(40.5, 60))
	leg("crane", _crane, Vector2(76.5, 57))
	leg("lift", _lift, Vector2(131.5, 47))
	leg("counterweight", _counterweight, Vector2(152.5, 30))
	leg("first throw", _first_throw, Vector2(203.5, 30))
	leg("stack and breakout", _stack_and_breakout, Vector2(217.5, 16))
	leg("relay", _relay, Vector2(250.5, -33))
	leg("last line", _last_line, Vector2(313.5, -37))


func _first_car() -> bool:
	await wait_at_the_start(START_TICKS)
	return await play_first_car() and await walk_to_the_checkpoint()


func _changeover() -> bool:
	return await play_changeover() and await walk_to_the_checkpoint()


func _crane() -> bool:
	return await play_crane_step() and await play_crane_swing() and await run_on_to_the_checkpoint(1)


func _lift() -> bool:
	return await play_lift() and await walk_to_the_checkpoint()


func _counterweight() -> bool:
	return await play_counterweight() and await walk_to_the_checkpoint()


func _first_throw() -> bool:
	return await play_first_throw() and await walk_to_the_checkpoint()


func _stack_and_breakout() -> bool:
	return await play_stack() and await play_breakout() and await walk_to_the_checkpoint()


func _relay() -> bool:
	return await play_relay() and await walk_to_the_checkpoint()


func _last_line() -> bool:
	return await play_last_line() and await run_on_to_the_checkpoint(1)


## ride the first carriage across the pit
func play_first_car() -> bool:
	var rail := rail_near(Vector2(12, 54))
	if not await stand_at(12.0):
		return fail("first car: stand at the pit edge")
	if not await catch_at_end(rail, 0):
		return fail("first car: catch the carriage")
	if not await ride_until(func() -> bool: return at_rail_end(rail, 1, 6.0)):
		return fail("first car: ride to the far end")
	await let_go()
	if not await until_landed(60, 32, 44, 120):
		return fail("first car: land on the far ledge")
	return await stand_at(40.5)


## hand over between two carriages
func play_changeover() -> bool:
	var first := rail_near(Vector2(42, 54))
	var second := rail_near(Vector2(61, 50))
	if not await stand_at(42.6):
		return fail("changeover: stand under the first carriage")
	if not await catch_at_end(first, 0):
		return fail("changeover: catch the first carriage")
	if not await ride_until(func() -> bool: return at_rail_end(first, 1, 10.0) and at_rail_end(second, 0, 24.0)):
		return fail("changeover: ride to where the ends meet")
	await let_go()
	if not await hook_onto(strap(second), 30):
		return fail("changeover: catch the second strap")
	if not await ride_until(func() -> bool: return at_rail_end(second, 1, 6.0)):
		return fail("changeover: ride the second carriage")
	await let_go()
	if not await until_landed(57, 71, 80, 120):
		return fail("changeover: land on the crane floor")
	return await stand_at(74.5)


## pull the first crate to the wall and climb it
func play_crane_step() -> bool:
	var crate := crate_near(Vector2(72, 56))
	if not await stand_at(96.4):
		return fail("crane step: reach the foot of the wall")
	if not await hook_onto(crate.global_position, 45) or not grappling_hook().is_pulling():
		return fail("crane step: reel the first crate in from the ground")
	var resting := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.x > 90.0 * T
	if not await until(resting, 300):
		return fail("crane step: the crate comes to rest by the wall (%s)" % (crate.global_position / T))
	await drop_the_crate()
	if not await hop_to(crate.global_position.x / T) or not landed_on(55, crate.global_position.x / T - 1.2, crate.global_position.x / T + 1.2):
		return fail("crane step: hop onto the crate")
	if not await climb_off(crate, 1, 99.0) or not landed_on(51, 97, 106):
		return fail("crane step: jump onto the wall")
	return true


## swing off the shelf crate over the pit, then stack a second crate
func play_crane_swing(shot_delay := CRANE_SHOT_DELAY) -> bool:
	var crate := crate_near(CRANE_CRATE)
	if not await stand_at(100.0):
		return fail("crane swing: stand at the pit")
	hold(1)
	if not await until(func() -> bool: return cell().x >= 105.6, 120):
		return fail("crane swing: run at the pit")
	await jump()
	for i in shot_delay:
		await wait(1)
	release_jump_after_the_peak()
	if not await hook_onto(crate.global_position + Vector2(-HookCrate.HALF, 0), 45) or grappling_hook().is_pulling():
		return fail("crane swing: the crate holds the hook from the air")
	if not await until(func() -> bool: return cell().x > 120.4 and cell().y < CRANE_SHELF - 0.5, 120):
		return fail("crane swing: swing up over the shelf")
	await let_go()
	hold(0)
	if not await until(player().is_on_floor, 120) or cell().y > CRANE_SHELF + 0.3:
		return fail("crane swing: land on the shelf or the crate")
	for i in 3:
		if player().global_position.x > crate.global_position.x + HookCrate.HALF:
			break
		await hop_to(crate.global_position.x / T + 2.2)
	if not landed_on(CRANE_SHELF, crate.global_position.x / T + 1.0, 129.0):
		return fail("crane swing: stand right of the crate")
	if not await stand_at(128.4):
		return fail("crane swing: reach the foot of the exit wall")
	if not await hook_onto(crate.global_position, 45) or not grappling_hook().is_pulling():
		return fail("crane swing: reel the shelf crate in")
	var resting := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.x > 125.0 * T
	if not await until(resting, 300):
		return fail("crane swing: the shelf crate comes to rest by the exit wall (%s)" % (crate.global_position / T))
	await drop_the_crate()
	if not await hop_to(crate.global_position.x / T) or not landed_on(CRANE_SHELF - 2, crate.global_position.x / T - 1.2, crate.global_position.x / T + 1.2):
		return fail("crane swing: hop onto the shelf crate")
	if not await climb_off(crate, 1, 131.0) or not landed_on(CRANE_SHELF - 6, 129, 140):
		return fail("crane swing: jump up the exit wall")
	return true


## ride the lift up past the waiting saw
func play_lift(saw_frac := LIFT_SAW_FRAC) -> bool:
	var lift := rail_near(Vector2(143, 42))
	var saw := saw_near(Vector2(139, 34))
	if not await stand_at(143.5):
		return fail("lift: stand under the lift")
	if not await until(func() -> bool: return absf(saw_phase(saw) - saw_frac) < 0.01, 600):
		return fail("lift: wait for the saw")
	if not await hook_onto(strap(lift), 30):
		return fail("lift: hook the waiting carriage")
	if not await ride_until(func() -> bool: return at_rail_end(lift, 1, 1.0) and lift._ride_speed == 0.0, 600):
		return fail("lift: ride to the top past the saw")
	await let_go()
	if not await until_landed(30, 150, 157, 120):
		return fail("lift: land in the tunnel")
	return await stand_at(152.5)


## reel a crate onto the plate so the rail runs
func place_the_counterweight() -> bool:
	var crate := crate_near(Vector2(158, 22))
	var plate := all_of("SwitchPlate")[0] as SwitchPlate
	var rail := rail_near(Vector2(174, 23))
	var spot := (plate.global_position.x + HookCrate.HALF + HookCrate.PLAYER_HALF + crate.stop_gap) / T
	if not await stand_at(spot):
		return fail("counterweight: stand beside the plate")
	if not await hook_onto(crate.global_position, 45) or not grappling_hook().is_pulling():
		return fail("counterweight: reel the crate in from the ground")
	var resting := func() -> bool: return crate.is_on_floor() and absf(crate.velocity.x) < 0.5 and crate.global_position.y > 28.0 * T
	if not await until(resting, 300):
		return fail("counterweight: the crate comes to rest (%s)" % (crate.global_position / T))
	await drop_the_crate()
	if not plate.is_on() or not rail.active:
		return fail("counterweight: the crate holds the plate down and the rail runs (crate %.2f, plate %.2f)" % [crate.global_position.x / T, plate.global_position.x / T])
	return true


## ride the switched rail over the spikes
func play_counterweight() -> bool:
	if not await place_the_counterweight():
		return false
	var rail := rail_near(Vector2(174, 23))
	if not await stand_at(174.5):
		return fail("counterweight: stand under the rail")
	if not await catch_at_end(rail, 0):
		return fail("counterweight: catch the carriage")
	if not await ride_until(func() -> bool: return at_rail_end(rail, 1, 6.0)):
		return fail("counterweight: ride over the spikes")
	await let_go()
	if not await until_landed(30, 200, 215, 120):
		return fail("counterweight: land on the far ledge")
	return await stand_at(203.5)


## throw off the first catapult onto the ledge
func play_first_throw(frac := THROW_FRAC) -> bool:
	var rail := rail_near(Vector2(208, 25))
	if not await stand_at(208.5):
		return fail("first throw: stand under the catapult")
	if not await throw(rail, frac, 1, "first throw"):
		return false
	if not await steer_to(218.0, 16, 214, 228):
		return fail("first throw: land on the ledge")
	return true


## two catapults up to the top ledge
func play_stack(frac := THROW_FRAC) -> bool:
	var second := rail_near(Vector2(220, 11))
	var third := rail_near(Vector2(207, -3))
	if not await stand_at(220.5):
		return fail("stack: stand under the second catapult")
	if not await throw(second, frac, -1, "stack"):
		return false
	if not await steer_to(207.5, 2, 205, 212):
		return fail("stack: land on the girder")
	if not await stand_at(207.5):
		return fail("stack: stand under the third catapult")
	if not await throw(third, frac, 1, "stack"):
		return false
	if not await steer_to(220.0, -12, 213, 228):
		return fail("stack: land on the top ledge")
	return true


## throw, hook the point over the cliff and let go onto the surface
func play_breakout(ticks := BREAKOUT_TICKS, shot_vy := BREAKOUT_SHOT_VY, frac := THROW_FRAC) -> bool:
	var rail := rail_near(Vector2(216, -17))
	var point := point_near(Vector2(229, -38))
	if not await stand_at(216.5):
		return fail("breakout: stand under the last catapult")
	if not await throw(rail, frac, 0, "breakout"):
		return false
	if not await until(func() -> bool: return player().velocity.y > shot_vy, 60):
		return fail("breakout: fly up toward the top of the throw")
	if not await hook_onto(bite(point), 30):
		return fail("breakout: hook the point over the cliff")
	hold(1)
	await wait(ticks)
	var released_at := cell()
	await let_go()
	if not await steer_to(231.5, SURFACE, 228.5, 245.0):
		return fail("breakout: land on the surface, let go at %s" % released_at)
	return true


## chain three carriages past two saws
func play_relay(lead := RELAY_SAW_LEAD) -> bool:
	var rails: Array[RailHook] = [rail_near(Vector2(259, -42)), rail_near(Vector2(278, -42)), rail_near(Vector2(297, -42))]
	var saws: Array[RailSaw] = [saw_near(Vector2(275, -47)), saw_near(Vector2(294, -47))]
	if not await stand_at(259.5):
		return fail("relay: stand under the first carriage")
	if not await hook_onto(strap(rails[0]), 30):
		return fail("relay: hook the first carriage")
	for i in rails.size():
		if not await ride_until(func() -> bool: return at_rail_end(rails[i], 1, 0.5), 300):
			return fail("relay: ride carriage %d to its end" % i)
		if i == saws.size():
			break
		if not await until(func() -> bool: return saw_rising_near_top(saws[i], lead), 400):
			return fail("relay: wait for saw %d" % i)
		await let_go()
		if not await hook_onto(strap(rails[i + 1]), 30):
			return fail("relay: catch carriage %d across the gap" % (i + 1))
	await let_go()
	if not await steer_to(316.0, -37, 311, 325):
		return fail("relay: drop onto the island")
	return true


## last catapult, hook the point over the spikes and swing onto the exit deck
func play_last_line(hold_ticks := LAST_LINE_TICKS, shot_vy := BREAKOUT_SHOT_VY, frac := THROW_FRAC) -> bool:
	var rail := rail_near(Vector2(322, -42))
	var point := point_near(Vector2(348, -62))
	if not await stand_at(322.5):
		return fail("last line: stand under the last catapult")
	if not await throw(rail, frac, 1, "last line"):
		return false
	if not await until(func() -> bool: return player().velocity.y > shot_vy, 60):
		return fail("last line: fly up")
	if not await hook_onto(bite(point), 30):
		return fail("last line: hook the point over the spikes")
	hold(1)
	await wait(hold_ticks)
	await let_go()
	if not await steer_to(352.0, -57, 347, 366):
		return fail("last line: land on the exit platform")
	return true


func rail_near(near: Vector2) -> RailHook:
	return nearest("RailHook", near) as RailHook


func crate_near(near: Vector2) -> HookCrate:
	return nearest("HookCrate", near) as HookCrate


func saw_near(near: Vector2) -> RailSaw:
	return nearest("RailSaw", near) as RailSaw


func point_near(near: Vector2) -> HookPoint:
	var best: HookPoint = null
	for node in all_of("HookPoint"):
		if node is RailHook:
			continue
		var point := node as HookPoint
		if best == null or point.global_position.distance_to(near * T) < best.global_position.distance_to(near * T):
			best = point
	return best


func bite(point: HookPoint) -> Vector2:
	return point.get_node("CollisionShape2D").global_position + Vector2(0, 2.5)


func strap(rail: RailHook) -> Vector2:
	return bite(rail.hook_point())


func hook_onto(target: Vector2, frames: int) -> bool:
	return await shoot(target) and await hooked_within(frames)


func saw_phase(saw: RailSaw, ahead := 0) -> float:
	return fposmod(saw.phase + saw.speed * (saw._tick + ahead) / float(Engine.physics_ticks_per_second) / saw.cycle_length(), 1.0)


func saw_rising_near_top(saw: RailSaw, within: float) -> bool:
	return saw.distance_at(saw._tick) < within and saw.distance_at(saw._tick + 1) < saw.distance_at(saw._tick)


func at_rail_end(rail: RailHook, end: int, within := 2.0) -> bool:
	return absf(rail._distance - (0.0 if end == 0 else rail.route_length())) < within


func ride_until(done: Callable, max_frames := 900) -> bool:
	return await until(func() -> bool: return done.call() or not grappling_hook().is_hooked(), max_frames) and grappling_hook().is_hooked()


func catch_at_end(rail: RailHook, end: int, within := 20.0, max_frames := 900) -> bool:
	var target := 0.0 if end == 0 else rail.route_length()
	var near := func() -> bool:
		var gap := absf(rail._distance - target)
		var closing := rail.mode != RailHook.Mode.CYCLE or absf(rail.distance_at(rail._tick + 1) - target) <= gap
		return gap < within and closing
	if not await until(near, max_frames):
		return fail("the carriage at %s never came near its %s end" % [(rail.global_position / T).round(), "first" if end == 0 else "last"])
	return await hook_onto(strap(rail), 45)


func throw(rail: RailHook, frac: float, direction: int, piece: String) -> bool:
	if not await catch_at_end(rail, 0):
		return fail("%s: catch the catapult" % piece)
	var rising := func() -> bool: return rail._distance >= frac * rail.route_length() and rail.distance_at(rail._tick + 1) > rail._distance
	if not await ride_until(rising, 240):
		return fail("%s: ride the up-stroke" % piece)
	await let_go()
	hold(direction)
	return true


func climb_off(crate: HookCrate, direction: int, target_x: float) -> bool:
	var near_edge := (crate.global_position.x - direction * (HookCrate.HALF - 4.0)) / T
	var far_edge := (crate.global_position.x + direction * (HookCrate.HALF - 6.0)) / T
	if not await stand_at(near_edge):
		return false
	hold(direction)
	if not await until(func() -> bool: return (cell().x - far_edge) * direction >= 0.0, 60):
		return false
	return await hop_to(target_x)


func drop_the_crate() -> void:
	await let_go()
	await wait(4)
