extends "res://tests/routes/level20_upper.gd"
## Rooms 1 to 5: the kindling stair, the clockwork, the ember chimney, the shade nave and the ram cistern

const FLIGHT_ONE: Array = [
	[Vector2(12, 453), [Vector3(5.5, 10.0, 450), Vector3(11.5, 16.0, 448)]],
	[Vector2(24, 449), [Vector3(17.5, 22.0, 446), Vector3(23.5, 28.0, 444)]],
	[Vector2(36, 445), [Vector3(29.5, 34.0, 442), Vector3(35.5, 40.0, 440)]],
	[Vector2(48, 441), [Vector3(41.5, 46.0, 438), Vector3(47.5, 52.5, 436)]],
]
const TURN: Array = [Vector3(54.5, 59.0, 433), Vector3(57.5, 51.5, 430), Vector3(53.5, 59.0, 427), Vector3(57.5, 51.5, 424),
		Vector3(50.5, 45.5, 422)]
const FLIGHT_TWO: Array = [
	[Vector2(36, 423), [Vector3(44.5, 39.5, 420), Vector3(38.5, 33.5, 418)]],
	[Vector2(24, 419), [Vector3(32.5, 27.5, 416), Vector3(26.5, 21.5, 414)]],
	[Vector2(12, 415), [Vector3(20.5, 15.5, 412), Vector3(14.5, 9.5, 410)]],
]

## vent cell, side to wait on, row to turn at, then where the glide lands: from x, to x, row
const VENTS: Array = [
	[Vector2(25, 359), 23.4, 348.5, Vector3(32.0, 33.0, 350)],
	[Vector2(31, 349), 34.6, 338.5, Vector3(23.0, 23.5, 340)],
	[Vector2(25, 339), 23.4, 328.5, Vector3(32.0, 33.0, 330)],
	[Vector2(31, 329), 34.6, 318.5, Vector3(23.0, 23.5, 320)],
	[Vector2(25, 319), 23.4, 308.5, Vector3(32.0, 33.0, 310)],
]
const LOFT: Array = [Vector3(8.5, 3.0, 407), Vector3(4.0, 9.5, 404)]


func play_vents(delay := 24) -> bool:
	for step_up: Array in VENTS:
		var vent := vent_at(step_up[0] + Vector2(0.5, 1.0))
		if not await stand_at(step_up[1]):
			return false
		if not await ride_vent(vent, 1 if step_up[1] < step_up[0].x else -1, delay, step_up[2], step_up[3]):
			return false
	return true


func play_slingshot_over(delay := 24, turn_row := 292.0) -> bool:
	var vent := vent_at(Vector2(31.5, 310))
	if not await stand_at(34.6):
		return false
	return await ride_vent(vent, -1, delay, turn_row, Vector3(51.0, 54.0, 302))


func play_climb_to_the_nave() -> bool:
	if not await stand_at(60.0):
		return false
	hold(1)
	await wall_climb(func() -> bool: return cell().y < 268.5)
	if not await steer_to(57.0, 272.0, 56.0, 58.6):
		return fail("missed the glass at the top of the shaft")
	return true


func play_first_crusher(delay := 0) -> bool:
	var crusher := crusher_at(Vector2(51, 265))
	if not await stand_at(54.0):
		return false
	if not await until(returning(crusher), 400):
		return fail("the first crusher never lifts")
	await wait(delay)
	return await run_to(48.4, -1)


func play_glass_jump(at := 47.0) -> bool:
	if not await run_to(at, -1):
		return false
	await jump()
	return await until_landed(272.0, 34.0, 39.5, 120) or fail("the jump over the shade's spikes %s" % where())


## jumps the shade's saw head on, so the shade is deepest when they pass
func play_shade_saw(delay := 0) -> bool:
	var saw: RailSaw = nearest("RailSaw", Vector2(30.0, 274.5))
	if not await stand_at(37.5):
		return false
	var heading := [saw.blade_position().x / T]
	var turned := func() -> bool:
		var x: float = saw.blade_position().x / T
		var right: bool = x > heading[0]
		heading[0] = x
		return right and x < 28.0
	if not await until(turned, 400):
		return fail("the saw never turns %s" % where())
	await wait(delay)
	if not await run_to(35.6, -1):
		return false
	if not await hop_to(25.5) or not landed_on(272.0, 22.6, 28.0):
		return fail("came down on the saw's track %s" % where())
	return true


func play_crusher_pair(delay := 0) -> bool:
	var later := crusher_at(Vector2(16, 265))
	if not await stand_at(23.4):
		return false
	if not await until(returning(later), 400):
		return fail("the crusher pair never lifts")
	await wait(delay)
	return await run_to(12.8, -1)


func play_nave_exit() -> bool:
	if not await hop_boards([Vector3(12.6, 10.2, 270)]):
		return false
	for step_up: Vector3 in [Vector3(10.2, 6.8, 267), Vector3(6.5, 3.2, 264), Vector3(3.2, 8.5, 262)]:
		if not await stand_at(step_up.x) or not await hop_to(step_up.y) or not landed_on(step_up.z, step_up.y - 2.0, step_up.y + 2.0):
			return fail("missed the step at %s %s" % [step_up, where()])
	return await walk_to_the_checkpoint()


func ram_state(ram: Ram) -> StringName:
	return ram.fsm.current_state.state_name


func play_ram(lead := 3.0) -> bool:
	var ram := nearest("Ram", Vector2(14.5, 262)) as Ram
	if not await hop_boards([Vector3(11.0, 19.0, 262)]):
		return false
	for charge in 4:
		if plug_open():
			break
		if not await dodge(ram, lead):
			return false
	if not plug_open():
		return fail("the plug still stands")
	return await walk_to_the_checkpoint()


func plug_open() -> bool:
	return all_of("CrackedBlock").all(func(block: Node2D) -> bool: return block.global_position.y < 259.0 * T)


## jumps the ram's charge once it is `lead` cells away
func dodge(ram: Ram, lead: float) -> bool:
	var coming := func() -> bool:
		var gap := (ram.global_position.x - player().global_position.x) / T
		return ram_state(ram) == &"CHARGE" and absf(gap) < lead and signf(ram.velocity.x) == -signf(gap)
	if not await until(coming, 900):
		return fail("the ram never charged")
	await jump()
	await until(func() -> bool: return player().is_on_floor(), 120)
	if deaths > 0 or player()._is_in_knockback:
		return fail("the ram caught me")
	return await until(func() -> bool: return ram_state(ram) != &"CHARGE", 240)


func play_flight(flight: Array, lead := 0) -> bool:
	for pair: Array in flight:
		if not await relay(pair[0] + Vector2(0.5, 1.0), pair[1], lead):
			return false
	return true


func play_turn() -> bool:
	return await hop_boards(TURN)


func play_loft(wait_for_swarm := true, linger := 0) -> bool:
	if not await hop_boards(LOFT):
		return false
	var swarm := nearest("MothSwarm", Vector2(23, 395)) as MothSwarm
	var e := lantern_at(Vector2(14.5, 396))
	if not await light(e, 8.0):
		return false
	if wait_for_swarm and not await until(func() -> bool: return swarm.light == e, 120):
		return fail("the swarm never turned to the lantern")
	await wait(linger)
	if not await stand_at(50.0):
		return false
	return await light(lantern_at(Vector2(59.5, 394)))


## the climb leaves the chimney to either side; out to the left it lands by the hole and hops over it
func play_chimney() -> bool:
	if not await stand_at(56.0):
		return false
	hold(-1)
	if not await wall_climb(func() -> bool: return cell().y < 378.2):
		return false
	if player().velocity.x < 0.0:
		hold(1)
		await glide_until(func() -> bool: return player().is_on_floor(), 120)
		hold(0)
		if landed_on(378.0, 58.0, 62.0):
			return true
		if not landed_on(378.0, 52.0, 55.5):
			return fail("fell back off the chimney %s" % where())
		return await hop_boards([Vector3(54.4, 59.5, 378)])
	if not await steer_to(60.0, 378.0, 58.0, 62.0):
		return fail("missed the ledge over the chimney %s" % where())
	return true


func play_ferris(leave_deg := -135.0) -> bool:
	var first := nearest("Cog", Vector2(46.5, 378.5)) as Cog
	var second := nearest("Cog", Vector2(37.5, 372.5)) as Cog
	if not await hop_boards([Vector3(58.4, 53.8, 378)]):
		return false
	if not await wait_for_platform(first, 10.0):
		return false
	if not await leap_to(first, -1) or not on_cog(first):
		return fail("missed the first cog")
	if not await ride_to(first, leave_deg):
		return false
	if not await leap_to(second, -1) or not on_cog(second):
		return fail("missed the second cog")
	if not await ride_to(second, -150.0):
		return false
	if not await hop_to(30.5) or not landed_on(370.0, 26.0, 32.0):
		return fail("missed the ledge %s" % where())
	return true


func play_pocket_crusher(delay := 0) -> bool:
	var crusher := crusher_at(Vector2(25, 366))
	if not await stand_at(27.4):
		return false
	if not await until(returning(crusher), 600):
		return fail("the crusher never lifts")
	await wait(delay)
	hold(-1)
	if not await until(func() -> bool: return cell().x < 23.3, 120):
		return fail("never reached the mouth")
	hold(0)
	if not await slam_down():
		return false
	return landed_on(376.0, 21.0, 24.0) or fail("missed the plate")


func play_hour_hand(recall_after := 12) -> bool:
	await wait(recall_after)
	if not await recall_now():
		return false
	if not await stand_at(16.5):
		return fail("blocked on the way to the hour hand")
	var hand := nearest("Cog", Vector2(8.5, 365.5)) as Cog
	if not await wait_for_platform(hand, 40.0):
		return false
	if not await leap_to(hand, -1) or not on_cog(hand):
		return fail("missed the hour hand")
	if not await ride_to(hand, -70.0):
		return false
	hold(1)
	await jump()
	if not await until_landed(360.0, 15.0, 22.0, 120):
		return fail("never reached the lip")
	return await walk_to_the_checkpoint()
