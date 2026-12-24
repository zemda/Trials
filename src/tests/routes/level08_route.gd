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
const SHOT_LAG := 2
const HOOK_SPEED := 800.0
const RIDE_BRAKE := 360.0
const BRAKE_LEAD := 3200.0


func _init() -> void:
	super("res://levels/level08/Level08.tscn")
	leg("cranes and lifts", _cranes_and_lifts)
	leg("catapults and ballast", _catapults_and_ballast, Vector2(203.5, 30))
	new_leg("forge and yard", _forge_and_yard, Vector2(448.5, 56))
	new_leg("lanes and hammers", _lanes_and_hammers, Vector2(631.5, 46))
	new_leg("wheels and engine", _wheels_and_engine, Vector2(825.5, 2))
	new_leg("convoy and belt", _convoy_and_belt, Vector2(503.5, -43))
	new_leg("the long shift", _the_long_shift, Vector2(671.5, -31))


func _cranes_and_lifts() -> bool:
	await wait_at_the_start(START_TICKS)
	return await play_first_car() and await play_changeover() and await play_crane_step() and await play_crane_swing() \
			and await play_lift() and await play_counterweight() and await walk_to_the_checkpoint()


func _catapults_and_ballast() -> bool:
	return await play_first_throw() and await play_stack() and await play_breakout() and await play_relay() \
			and await play_last_line() and await play_ballast() and await play_plunge() and await walk_to_the_checkpoint()


func _forge_and_yard() -> bool:
	return await play_forge() and await play_yard() and await walk_to_the_checkpoint()


func _lanes_and_hammers() -> bool:
	return await play_two_lanes() and await play_borrowed_seconds() and await play_two_hammers() \
			and await play_three_doors() and await stand_at(825.5)


func _wheels_and_engine() -> bool:
	return await play_coasting() and await play_gear_train() and await play_timetable() and await play_man_engine() \
			and await walk_to_the_checkpoint()


func _convoy_and_belt() -> bool:
	return await play_convoy() and await play_belt() and await walk_to_the_checkpoint()


func _the_long_shift() -> bool:
	return await play_shift_to_the_wheels() and await play_shift_wheels() and await play_shift_lanes() and await play_shift_home()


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


## drop a crate down each chute and land on it
func play_ballast() -> bool:
	# the crate, the edge of its chute he stands at, his side of it and the row of the deck
	var chutes := [[375.0, 386.0, 1, -50.0], [412.0, 403.0, -1, -35.0], [382.0, 391.0, 1, -20.0]]
	if not await stand_at(361.0):
		return fail("ballast: walk to the end of the deck")
	await _leap(1, 364.8)
	await _brake_at(377.8)
	await wait(25)
	await _hop(1, 380.6, 12)
	for k in chutes.size():
		var chute: Array = chutes[k]
		var edge: float = chute[1]
		var side: int = chute[2]
		var row: float = chute[3]
		var crate := crate_near(Vector2(chute[0], row - 1.0))
		if not await _brake_at(edge + 1.6 * side):
			return fail("ballast: stand by chute %d" % k)
		await wait(6)
		if not await hook_onto(crate.global_position, 40):
			return fail("ballast: hook crate %d" % k)
		await until(func() -> bool: return crate.global_position.y / T > row + 2.0, 240)
		await let_go()
		await wait(20)
		await _brake_at(edge + 0.5 * side)
		# creeps over the edge so he drops along the same wall
		for i in 60:
			hold(-side)
			await wait(2)
			hold(0)
			await wait(3)
			if _at().y > row + 0.4:
				break
		hold(side)
		await until(player().is_on_floor, 160)
		hold(0)
		if deaths > 0:
			return false
		await wait(4)
		hold(side)
		await wait(3)
		press("move_up")
		await wait(21)
		release("move_up")
		await until(player().is_on_floor, 60)
		hold(0)
	return deaths == 0


## ride the car down the shaft and let go at the bottom
func play_plunge() -> bool:
	var car := rail_near(Vector2(411, -10))
	await _brake_at(410.3)
	if not await hook_onto(strap(car), 30):
		return fail("plunge: hook the car")
	await until(func() -> bool: return _at().x > 436.0, 400)
	await let_go()
	hold(1)
	return await until_landed(56, 442, 447, 100) or fail("plunge: land beyond the spikes")


## take the crate along as a shelter from the presses and leave it on the plate
func play_forge() -> bool:
	hold(1)
	await until(func() -> bool: return _at().x > 448.3, 300)
	press("move_up")
	await wait(24)
	release("move_up")
	await until(player().is_on_floor, 100)
	hold(0)
	await _walk_over(455.4)
	var crate := crate_near(Vector2(453, 55))
	var last: Node2D = null
	for k in 3:
		if not await _press_beat(459.0 + 8.0 * k, 50.0, crate, last):
			return false
		last = _press(459.0 + 8.0 * k, 50.0)
	await until(func() -> bool: return _rising(last, 3.0), 400)
	await _leap(1, 482.2)
	await _brake_at(491.5)
	await _pull(crate, func() -> bool: return crate.global_position.y / T > 57.5)
	hold(-1)
	await until(func() -> bool: return _at().x < 487.4, 100)
	hold(0)
	await until(func() -> bool: return player().is_on_floor() and _at().y > 60.0, 100)
	await _leap(1, _at().x)
	await _brake_at(494.9)
	await _pull(crate, _beside.bind(crate))
	last = null
	for k in 4:
		if not await _press_beat(496.0 + 8.0 * k, 58.0, crate, last):
			return false
		last = _press(496.0 + 8.0 * k, 58.0)
	await until(func() -> bool: return _rising(last, 1.9), 400)
	await _brake_at(530.1)
	await _pull(crate, _beside.bind(crate))
	await wait(20)
	hold(1)
	await until(func() -> bool: return _at().x > 533.5, 120)
	return deaths == 0 or fail("forge: get through the gate")


## park the two cranes from the plate and swing over them, then let the crate run the third
func play_yard() -> bool:
	var first := rail_near(Vector2(554, 38))
	var second := rail_near(Vector2(572, 55))
	await _walk_over(539.0)
	await _brake_at(541.3)
	await until(func() -> bool: return _car(first).y > 50.6 and _car(second).y < 43.2, 900)
	hold(1)
	await until(func() -> bool: return _at().x >= 545.2, 200)
	await jump()
	await wait(8)
	if not await hook_onto(strap(first), 30):
		return fail("yard: hook the first crane")
	await wait(40)
	await let_go()
	if not await hook_onto(strap(second), 40):
		return fail("yard: hook the second crane")
	hold(1)
	await until(func() -> bool: return _at().x > 573.4 and player().velocity.y < 0.0 and player().velocity.x > 0.0, 200)
	await let_go()
	if not await until_landed(50, 573, 600, 120):
		return fail("yard: land on the ledge")
	var crate := crate_near(Vector2(618, 53))
	await _brake_at(599.4)
	await _pull(crate, func() -> bool: return crate.global_position.x / T < 603.6)
	var third := rail_near(Vector2(609, 57))
	await until(func() -> bool: return _car(third).y < 44.0 and _car(third).x < 610.0, 900)
	await jump()
	await wait(6)
	if not await _catch(third):
		return fail("yard: hook the third crane")
	await until(func() -> bool: return _car(third).x > 622.5, 300)
	await let_go()
	return await until_landed(46, 622, 640, 200) or fail("yard: land behind the third crane")


## change between the two chains before each blade
func play_two_lanes() -> bool:
	await _walk_over(631.0)
	var low := func(at: Vector2) -> bool: return _on_line(at, 42.5, 638.0, 640.0)
	var car := await _entering(_car_near.bind(Vector2(638, 42), low))
	if not await _catch(car):
		return fail("two lanes: hook the lower chain")
	var height := 42.5
	for x: float in [650.0, 665.0, 685.0, 700.0, 720.0, 735.0]:
		await until(func() -> bool: return _at().x > x, 400)
		height = 36.5 if height > 40.0 else 42.5
		# the straps of the two chains ride exactly above each other
		var next := _car_near(Vector2(_car(car).x, height), _line(height, _car(car).x - 2.0, _car(car).x + 2.0))
		if next == null:
			return fail("two lanes: no strap at %.0f" % x)
		await let_go()
		if not await _catch(next):
			return fail("two lanes: change chains at %.0f" % x)
		car = next
	await until(func() -> bool: return _at().x > 766.0, 400)
	await let_go()
	hold(1)
	return await until_landed(47, 766, 780, 200) or fail("two lanes: land on the ledge")


## two cars that only run for a while after their plates
func play_borrowed_seconds() -> bool:
	await _walk_over(776.0)
	hold(1)
	await until(func() -> bool: return _at().x > 783.6)
	if not await hook_onto(strap(rail_near(Vector2(786, 40))), 30):
		return fail("borrowed seconds: hook the first car")
	await until(func() -> bool: return _at().x > 817.0, 200)
	await let_go()
	await until(player().is_on_floor, 100)
	hold(-1)
	await until(func() -> bool: return player().velocity.x <= 0.0, 90)
	await _brake_at(825.5)
	var blade: Node2D = nearest("RailSaw", Vector2(835, 46)).get_child(0)
	var was := blade.global_position.x
	for i in 400:
		was = blade.global_position.x
		await step()
		if blade.global_position.x > was and blade.global_position.x / T > 837.0 and blade.global_position.x / T < 839.0:
			break
	hold(1)
	for i in 200:
		await step()
		var gap := blade.global_position.x / T - _at().x
		if gap > 0.0 and gap < 3.4 and player().is_on_floor():
			await jump()
		if _at().x > 841.4 or deaths > 0:
			break
	if not await hook_onto(strap(rail_near(Vector2(844, 40))), 30):
		return fail("borrowed seconds: hook the second car")
	await until(func() -> bool: return _at().x > 871.5, 200)
	await let_go()
	return await until_landed(53, 871, 886, 100) or fail("borrowed seconds: land on the ledge")


## swung in a circle, the moment of letting go picks the ledge
func play_two_hammers() -> bool:
	await _walk_over(879.0)
	await _brake_at(887.5)
	if not await _hammer(rail_near(Vector2(889, 46)), 153, 1) or not landed_on(33, 900, 912):
		return fail("two hammers: straight up to the first ledge")
	await _brake_at(905.0)
	if not await _hammer(rail_near(Vector2(917, 24)), 165, -1):
		return fail("two hammers: up and left")
	return landed_on(24, 885, 910) or fail("two hammers: land on the second ledge")


## one hammer, three ledges, the two plates open the gate
func play_three_doors() -> bool:
	var hammer := rail_near(Vector2(857, 15))
	await _walk_over(892.0)
	await _leap(-1, 870.6)
	await _brake_at(857.5)
	if not await _hammer(hammer, 164, 1):
		return fail("three doors: to the right ledge")
	await _brake_at(879.2)
	await wait(5)
	await _leap(-1, 869.3)
	await _brake_at(857.5)
	if not await _hammer(hammer, 142, -1):
		return fail("three doors: to the left ledge")
	await _brake_at(831.0)
	await wait(5)
	await _leap(1, 840.8)
	await _brake_at(857.5)
	if not await _hammer(hammer, 153, -1):
		return fail("three doors: to the door ledge")
	hold(-1)
	return await until(func() -> bool: return _at().x < 821.0, 200) or fail("three doors: through the gate")


## let go before each blade, dive under it and catch the same car again
func play_coasting() -> bool:
	var car := rail_near(Vector2(814, -12))
	await _walk_over(820.0)
	hold(-1)
	await until(func() -> bool: return _at().x < 818.4)
	if not await hook_onto(strap(car), 30):
		return fail("coasting: hook the car")
	# the blade, how far behind it the car is shot and how far the car has to be past
	for blade: Array in [[788.5, 3.0, 1.0], [732.5, 3.8, 1.5]]:
		var x: float = blade[0]
		await until(func() -> bool: return _at().x < x + 8.0, 400)
		await let_go()
		hold(-1)
		await until(func() -> bool: return _at().x < x - blade[1] and _car(car).x < x - blade[2], 60)
		if not await _catch(car):
			return fail("coasting: catch the car behind the blade at %.0f" % x)
		await wait(60)
	await until(func() -> bool: return _at().x < 698.0, 300)
	await let_go()
	return await until_landed(2, 680, 700, 200) or fail("coasting: land on the ledge")


## from wheel to wheel, up on one and down on the next
func play_gear_train() -> bool:
	await _walk_over(685.0)
	hold(-1)
	await until(func() -> bool: return _at().x < 684.7)
	hold(0)
	var first := func(at: Vector2) -> bool: return at.x > 677.0 and at.x < 680.0 and at.y > -8.0 and at.y < -5.0
	var car := await _entering(_car_near.bind(Vector2(679, -6), first))
	if not await _catch(car):
		return fail("gear train: hook the first wheel")
	for k in range(1, 6):
		var hub := 674.5 - 17.0 * k
		var falling := k % 2 == 0
		var mate := func(at: Vector2) -> bool:
			var above := _car(car).y - at.y
			return at.x > hub + 2.0 and at.x < hub + 6.8 and (above > 2.0 and above < 7.0 if falling else above > 2.6 and above < 6.6)
		await until(func() -> bool: return _car(car).x < hub + 13.0 and (not falling or _car(car).y > 1.0) and _car_near(_car(car), mate) != null, 500)
		if not falling:
			# the own strap has to rise out of the shot
			await wait(5)
		var next := _car_near(_car(car), mate)
		if next == null or deaths > 0:
			return fail("gear train: no strap for wheel %d" % (k + 1))
		await let_go()
		car = next
		if not await _catch(car):
			return fail("gear train: change to wheel %d" % (k + 1))
		await wait(40)
	await until(func() -> bool: return _car(car).x < 588.0 and _car(car).y < -6.0 and player().velocity.x <= 0.0, 900)
	await let_go()
	hold(-1)
	return await until_landed(4, 570, 590, 200) or fail("gear train: land behind the last wheel")


## one strap forward before each moving blade
func play_timetable() -> bool:
	await _walk_over(573.0)
	hold(-1)
	await until(func() -> bool: return _at().x < 571.2)
	hold(0)
	var car := await _entering(_even_strap)
	if car == null or not await _catch(car):
		return fail("timetable: hook a strap")
	var no := _place(car)
	for x: float in [554.5, 534.5]:
		await until(func() -> bool: return _at().x < x - 2.6, 300)
		await let_go()
		no += 1
		car = _strap_no(no)
		if car == null or not await _catch(car):
			return fail("timetable: take the strap in front at %.0f" % x)
		await wait(60)
	await until(func() -> bool: return _at().x < 506.0, 400)
	await let_go()
	return await until_landed(-2, 496, 508, 200) or fail("timetable: land on the ledge")


## six straps that go up and down against each other
func play_man_engine() -> bool:
	await _walk_over(489.0)
	for k in 6:
		var rod := rail_near(Vector2(485 if k % 2 == 0 else 493, 22 - 12 * k))
		# the dead point, and his swing has to have him between the two rods
		await _entering(func() -> RailHook: return rod if rod.distance_at(rod._tick) < 0.8 * T and rod.distance_at(rod._tick + 1) >= rod.distance_at(rod._tick) \
				and (k == 0 or absf(_at().x - 489.0) < 5.0) else null)
		if k > 0:
			await let_go()
		if not await _catch(rod):
			return fail("man engine: hook strap %d" % (k + 1))
	await until(func() -> bool: return _at().x > 494.6, 200)
	await let_go()
	hold(1)
	return await until_landed(-43, 498, 506, 200) or fail("man engine: land on the top ledge")


## the blades travel along, change lane to fall back or get ahead
func play_convoy() -> bool:
	await _walk_over(503.4)
	var car := await _entering(_car_near.bind(Vector2(507, -49.5), _line(-49.5, 506.6, 507.4)))
	if not await _catch(car):
		return fail("convoy: hook the slow lane")
	hold(1)
	await until(func() -> bool: return _at().x > 519.0, 300)
	for k in 4:
		var up := k % 2 == 0
		var next: RailHook = null
		for i in 500:
			next = _car_near(_at(), _line(-54.5, _at().x - 8.0, _at().x - 4.0) if up else _line(-49.5, _at().x + 1.0, _at().x + 9.0))
			if next != null and (_car(next).x - _at().x > -6.4 if up else _car(next).x - _at().x < 4.8):
				break
			await step()
			if deaths > 0:
				break
		if next == null or deaths > 0:
			return fail("convoy: change %d" % (k + 1))
		await let_go()
		hold(1)
		if not up:
			await wait(16)
		if not await _catch(next):
			return fail("convoy: catch after change %d" % (k + 1))
	await until(func() -> bool: return _at().x > 599.0, 400)
	await let_go()
	hold(1)
	return await until_landed(-41, 599, 610, 120) or fail("convoy: land on the ledge")


## strap after strap against the chain that carries back
func play_belt() -> bool:
	await _walk_over(610.3)
	var first := _line(-49.5, 622.0, 626.5)
	var car := await _entering(_car_near.bind(Vector2(624, -49), first))
	if not await _catch(car):
		return fail("belt: hook the first strap")
	for k in 12:
		await until(func() -> bool: return absf(_at().x - _car(car).x) < 1.5 or _at().x > 645.0, 90)
		if _at().x > 644.5 or deaths > 0:
			break
		var ahead := func(at: Vector2) -> bool: return _on_line(at, -49.5, _car(car).x + 8.0, _car(car).x + 15.0)
		await until(func() -> bool: return _car_near(_car(car), ahead) != null, 60)
		var next := _car_near(_car(car), ahead)
		if next == null:
			return fail("belt: no strap ahead at %.1f" % _at().x)
		await let_go()
		if not await _catch(next):
			return fail("belt: strap %d" % (k + 2))
		car = next
	await let_go()
	hold(1)
	return await until_landed(-41, 644, 669, 200) or fail("belt: land on the ledge")


## the first hammer and the car with its blade
func play_shift_to_the_wheels() -> bool:
	await _walk_over(674.0)
	await _brake_at(683.0)
	if not await hook_onto(strap(rail_near(Vector2(684, -38))), 40):
		return fail("long shift: hook the first hammer")
	await wait(142)
	await let_go()
	hold(1)
	await until(func() -> bool: return _at().x > 702.5, 60)
	var car := rail_near(Vector2(717, -60))
	if not await _catch(car):
		return fail("long shift: hook the car")
	await until(func() -> bool: return _at().x > 749.0, 200)
	await let_go()
	hold(1)
	await until(func() -> bool: return _at().x > 761.5, 60)
	if not await _catch(car):
		return fail("long shift: catch the car behind the blade")
	await until(func() -> bool: return _at().x > 799.0, 300)
	hold(0)
	return deaths == 0


## two wheels, then the throw off the second into the next hammer
func play_shift_wheels() -> bool:
	var upper_left := func(at: Vector2) -> bool: return at.x > 806.0 and at.x < 809.5 and at.y > -49.5 and at.y < -46.0
	var car := await _entering(_car_near.bind(Vector2(807, -48), upper_left))
	await let_go()
	if not await _catch(car):
		return fail("long shift: hook wheel A")
	var mate := func(at: Vector2) -> bool: return at.x > 822.5 and at.x < 828.0 and at.y - _car(car).y < -2.6 and at.y - _car(car).y > -6.6
	await until(func() -> bool: return _car(car).x > 817.5 and _car_near(_car(car), mate) != null, 500)
	var next := _car_near(_car(car), mate)
	await let_go()
	if next == null or not await _catch(next):
		return fail("long shift: change to wheel B")
	var hammer := rail_near(Vector2(852, -34))
	await until(func() -> bool: return _car(next).x > 830.5 and _car(next).y < -48.0, 600)
	await let_go()
	hold(1)
	await wait(5)
	await until(func() -> bool: return _car(hammer).y - _at().y < 12.3 and _at().x > 832.0, 60)
	if not await _catch(hammer):
		return fail("long shift: hook the second hammer")
	hold(0)
	await wait(145)
	await let_go()
	hold(1)
	await wait(16)
	return deaths == 0


## lower chain, upper chain, girder
func play_shift_lanes() -> bool:
	var low := func(at: Vector2) -> bool: return _on_line(at, -49.5, _at().x + 0.5, _at().x + 9.0)
	await until(func() -> bool: return _car_near(Vector2(_at().x + 4.0, -50), low) != null, 20)
	var car := _car_near(Vector2(_at().x + 4.0, -50), low)
	if car == null or (not await _catch(car) and not grappling_hook().hooked):
		return fail("long shift: hook the lower chain")
	# a strap coming up the loop can take the hook on its way
	car = _car_near(grappling_hook()._hook_position / T, func(_from: Vector2) -> bool: return true)
	hold(0)
	var up := func(at: Vector2) -> bool: return _on_line(at, -55.5, _car(car).x + 2.0, _car(car).x + 7.0)
	await wait(20)
	await until(func() -> bool: return _car_near(_car(car), up) != null, 200)
	var next := _car_near(_car(car), up)
	await let_go()
	if next == null or not await _catch(next):
		return fail("long shift: change to the upper chain")
	await until(func() -> bool: return _at().x > 903.0, 400)
	await let_go()
	hold(1)
	return await until_landed(-42, 908, 925, 200) or fail("long shift: land on the girder")


## the bend onto the deck, the lift and the exit
func play_shift_home() -> bool:
	await _brake_at(923.0)
	var bend := rail_near(Vector2(926, -51))
	# coming back and far enough out that the hook bites before it turns
	await _entering(func() -> RailHook:
		var at := bend.distance_at(bend._tick)
		return bend if at > 7.0 * T and at < 9.0 * T and bend.distance_at(bend._tick + 1) < at else null)
	if not await _catch(bend):
		return fail("long shift: hook the bend")
	await until(func() -> bool: return bend.distance_at(bend._tick + 1) > bend.distance_at(bend._tick), 100)
	await until(func() -> bool: return _car(bend).x > 932.0, 200)
	await let_go()
	hold(1)
	if not await until_landed(-35, 943, 988, 200):
		return fail("long shift: land on the deck")
	var lift := rail_near(Vector2(978, -44))
	await _brake_at(975.5)
	if not await _catch(lift):
		return fail("long shift: hook the lift")
	await until(func() -> bool: return _car(lift).y < -65.0, 300)
	await let_go()
	hold(1)
	await until(func() -> bool: return player().is_on_floor() and _at().x > 978.5, 100)
	return await until(func() -> bool: return level.is_completed(), 200) or level.is_completed() or fail("long shift: reach the exit")


func _at() -> Vector2:
	return player().global_position / T


func _car(rail: RailHook) -> Vector2:
	return rail.carriage_position() / T


func _on_line(at: Vector2, row: float, from: float, to: float) -> bool:
	return absf(at.y - row) < 0.3 and at.x > from and at.x < to


func _line(row: float, from: float, to: float) -> Callable:
	return func(at: Vector2) -> bool: return _on_line(at, row, from, to)


## the rail whose strap is closest to `to` among those `ok` accepts
func _car_near(to: Vector2, ok: Callable) -> RailHook:
	var best: RailHook = null
	for r: RailHook in all_of("RailHook"):
		var at := _car(r)
		if ok.call(at) and (best == null or at.distance_to(to) < _car(best).distance_to(to)):
			best = r
	return best


# timetable straps run 10 cells apart at 7.5 cells a second
func _place(rail: RailHook) -> int:
	return roundi((570.5 - _car(rail).x - 7.5 * rail._tick / 60.0) / 10.0)


func _even_strap() -> RailHook:
	for r: RailHook in all_of("RailHook"):
		if _on_line(_car(r), -7.5, 567.0, 569.0) and posmod(_place(r), 2) == 0:
			return r
	return null


## waits for a strap to come into the window anew, so every try shoots at the same point of its way
func _entering(find: Callable) -> RailHook:
	await until(func() -> bool: return find.call() == null, 900)
	await until(func() -> bool: return find.call() != null, 900)
	return find.call()


func _strap_no(no: int) -> RailHook:
	for r: RailHook in all_of("RailHook"):
		var at := _car(r)
		if _on_line(at, -7.5, 500.0, 571.0) and _place(r) == no:
			return r
	return null


## shoots where a moving strap will be once the hook gets there
func _catch(rail: RailHook) -> bool:
	if rail == null or deaths > 0:
		return false
	var hand: Vector2 = grappling_hook().global_position
	var target := strap(rail)
	var offset := target - rail.carriage_position()
	var coasting := rail.mode == RailHook.Mode.RIDE and absf(rail._ride_speed) > 5.0
	for i in 6:
		var flight := ceili(hand.distance_to(target) / (HOOK_SPEED / 60.0)) + SHOT_LAG
		if rail.mode == RailHook.Mode.CYCLE:
			target = rail.global_position + rail.point_at(rail.distance_at(rail._tick + flight)) + offset
		elif coasting:
			# a ride car that was let go brakes on its way home
			var t := minf(flight / 60.0, absf(rail._ride_speed) / RIDE_BRAKE)
			target = rail.global_position + rail.point_at(rail._distance + rail._ride_speed * t - signf(rail._ride_speed) * RIDE_BRAKE / 2.0 * t * t) + offset
		else:
			var way := (rail.point_at(rail._distance + 4.0) - rail.point_at(rail._distance)).normalized()
			target = strap(rail) + way * rail._ride_speed * flight / 60.0
	if not await shoot(target) or not await hooked_within(45):
		return false
	return strap(rail).distance_to(grappling_hook()._hook_position) <= 44.0


# brakes early and stops short of x, the timed beats are built on this, not on stand_at
func _brake_at(x: float) -> bool:
	release("move_up")
	var direction := signf(x - _at().x)
	hold(int(direction))
	await until(func() -> bool: return (x - _at().x) * direction < player().velocity.x ** 2 / BRAKE_LEAD / T + 0.1, 300)
	hold(0)
	return await until(func() -> bool: return absf(player().velocity.x) < 8.0 and player().is_on_floor(), 60)


## walks to x, jumping whatever stops him
func _walk_over(x: float) -> void:
	var still := 0
	var last := INF
	for i in 500:
		if (absf(_at().x - x) < 0.5 and player().is_on_floor()) or deaths > 0:
			break
		hold(int(signf(x - _at().x)) if absf(_at().x - x) > 0.4 else 0)
		still = still + 1 if absf(_at().x - last) < 0.02 and player().is_on_floor() else 0
		last = _at().x
		if still > 6:
			press("move_up")
			await wait(22)
			release("move_up")
			still = 0
		await step()
	hold(0)


## runs towards direction, jumps at x and holds until the ground
func _leap(direction: int, x: float) -> void:
	hold(direction)
	await until(func() -> bool: return (_at().x - x) * direction >= 0.0, 200)
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	release("move_up")
	await until(player().is_on_floor, 150)


func _hop(direction: int, x: float, held: int) -> void:
	hold(direction)
	await until(func() -> bool: return (_at().x - x) * direction >= 0.0, 200)
	press("move_up")
	await wait(held)
	release("move_up")
	await until(player().is_on_floor, 150)
	hold(0)


func _pull(crate: Node2D, done: Callable) -> void:
	await hook_onto(crate.global_position, 40)
	await until(done, 260)
	await let_go()


func _beside(crate: Node2D) -> bool:
	return _at().x - crate.global_position.x / T < 1.75


func _press(x: float, row: float) -> Crusher:
	return nearest("Crusher", Vector2(x, row)) as Crusher


func _rising(press_node: Node2D, below: float) -> bool:
	var p := press_node as Crusher
	return p.state == Crusher.State.RETURN and p.travel <= below * T


## waits for the press to go up, pulls the crate beside him and lets it take the blow
func _press_beat(x: float, row: float, crate: Node2D, last: Node2D) -> bool:
	var coming := _press(x, row)
	await until(func() -> bool: return _rising(coming, 3.7), 500)
	if last != null:
		await until(func() -> bool: return _rising(last, 3.7), 100)
	await _brake_at(x + 4.9)
	await hook_onto(crate.global_position, 30)
	await until(_beside.bind(crate), 200)
	await let_go()
	await until(func() -> bool: return coming.state == Crusher.State.SLAM, 300)
	return deaths == 0 or fail("forge: under the press at %.0f" % x)


func _hammer(hammer: RailHook, held: int, direction: int) -> bool:
	await until(func() -> bool: return hammer.travelled() < 1.0, 500)
	if not await hook_onto(strap(hammer), 40):
		return false
	await wait(held)
	await let_go()
	hold(direction)
	return await until(player().is_on_floor, 300)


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
