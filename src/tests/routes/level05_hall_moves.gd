extends "res://tests/routes/level05_moves.gd"
## The way from the old exit over the sea to the dry halls of the house.

## share of the lamps' cycle at which the run over the stones starts
const LAMP_START := 0.18
const BELL_HOLDS := [214.0, 222.0, 230.0, 218.0, 226.0]


func play_avenue() -> bool:
	await stand_at(447.0)
	var lamp: Pendulum = nearest("Pendulum", Vector2(466, -110))
	var cycle := func() -> float: return fposmod(lamp._tick / (lamp.period() * Engine.physics_ticks_per_second) + lamp.phase, 1.0)
	if not await until(func() -> bool: return absf(cycle.call() - LAMP_START) < 0.01, 400):
		return fail("avenue: the first lamp comes round")
	for stone in [[453.7, 466.5, -98], [468.7, 482.5, -95], [484.7, 498.6, -92]]:
		await leap(stone[0], stone[1])
		await drift_to(stone[1], stone[2])
	await hop_past(501.7, 1, Vector2(514.6, -92), 511, 519)
	return await hop_past(517.7, 1, Vector2(528.4, -92), 526, 531) or fail("avenue: the tower door")


func play_clock() -> bool:
	var hands := all_of("Pendulum").filter(func(b: Node2D) -> bool: return absf(b.global_position.x / T - 543.5) < 1.0 and absf(b.global_position.y / T + 99.0) < 1.5)
	var past_eight := func(hand: Pendulum) -> bool:
		var degrees := fposmod(rad_to_deg(hand.angle_at(hand._tick)) + 180.0, 360.0) - 180.0
		return degrees > -42.0 and degrees < -30.0
	if not await until(func() -> bool: return hands.any(past_eight), 600):
		return fail("clock: a hand passes eight")
	await hop_past(529.8, 1, Vector2(539.6, -91), 537, 542)
	hold(1)
	await run_to(540.6, 1)
	press("move_up")
	await wait(4)
	release("move_up")
	await drift_to(547.4, -91)
	await stand_at(548.4)
	await hop_past(548, 1, Vector2(550.6, -94), 548, 553, 5)
	await stand_at(551.4)
	await hop_past(551, 1, Vector2(553.7, -98), 552, 556, 5)
	await stand_at(553.4)
	await hop_past(553, -1, Vector2(551.0, -102), 548, 553, 5)
	await stand_at(549.5)
	return await hop_past(551.5, 1, Vector2(558.4, -104), 555, 561) or fail("clock: out of the tower")


func play_causeway() -> bool:
	await stand_at(560.5)
	for edge in [566.8, 589.8, 602.0, 617.8, 635.8, 649.2, 661.8]:
		await run_and_jump_at(edge, 1)
		for i in 130:
			await step()
			release_jump_after_the_peak()
			if interrupted() or (i > 3 and player().is_on_floor()):
				break
		release("move_up")
		if interrupted():
			return fail("causeway: the jump at %.0f" % edge)
	return await stand_at(675.0)


## hangs still, lets the Wisp fix its aim and climbs out of the line, so the dash breaks the window
func draw_the_shot(wisp: Wisp, rope: Rope, held: float) -> bool:
	if not await climb(rope, held):
		return false
	if not await until(func() -> bool: return wisp.aim_locked, 400):
		return false
	await climb(rope, held - 38.0)
	await until(func() -> bool: return wisp_state(wisp) in [&"RECOVER", &"RETURN"], 60)
	return rope.is_held()


func play_bell() -> bool:
	await stand_at(675.0)
	var wisp := wisp_near(Vector2(678, -96))
	var rope: Rope = nearest("Rope", Vector2(685, -109))
	var window := block_cells(689, 690, -97, -95)
	await run_and_jump_at(676.6, 1)
	if not await grab(rope, 90):
		return fail("bell: catch the rope")
	hold(0)
	for held: float in BELL_HOLDS:
		if blocks_left(window) == 0:
			break
		if not await draw_the_shot(wisp, rope, held):
			return fail("bell: a shot at %.0f px of rope" % held)
	await climb(rope, 226.0)
	await pump_and_let_go(rope, 1, 6.0)
	return await until_landed(-94, 689, 698, 120) or fail("bell: through the window")


## whether every hound under the pen is west of x or still asleep
func pack_west(x: float) -> bool:
	for hound: Hound in all_of("Hound"):
		var at := hound.global_position / T
		if absf(at.y + 86.0) < 4.0 and at.x < 757.0 and (hound.is_asleep() or at.x > x):
			return false
	return true


func play_pen() -> bool:
	await stand_at(694.0)
	await run_and_jump_at(697.2, 1)
	await drift_to(711.0, -91)
	await stand_at(709.4)
	await stand_at(710.0)
	await run_and_jump_at(715.6, 1)
	await drift_to(728.0, -91)
	await stand_at(728.0)
	if not await until(func() -> bool: return pack_west(728.0), 600):
		return fail("pen: the pack goes west")
	await run_and_jump_at(742.0, 1)
	await run_to(755.0, 1)
	await until(func() -> bool: return player().is_on_floor(), 90)
	if not await climb_shaft(-110.6, 1, -1):
		return fail("pen: up the shaft")
	hold(-1)
	return await until(func() -> bool: return player().is_on_floor(), 90)


func play_library() -> bool:
	for bay: Array in [[750.6, 741.0], [740.0, 729.0], [728.0, 718.0]]:
		var stamp: Crusher = nearest("Crusher", Vector2(bay[1], -117))
		await stand_at(bay[0])
		var on_its_way_up := func() -> bool: return stamp.state == Crusher.State.RETURN and crusher_back(stamp) < -113.0
		if not await until(on_its_way_up, 400):
			return fail("library: the stamp at %.0f goes up" % bay[1])
	return await run_to(712.0, -1)


## calls the stamp, rides its back up and changes sides between the saws
func play_weight() -> bool:
	await stand_at(708.0)
	var stamp: Crusher = nearest("Crusher", Vector2(700, -133))
	await stand_at(705.2)
	hold(-1)
	await until(func() -> bool: return stamp.state != Crusher.State.IDLE, 200)
	await stand_at(705.2)
	await until(func() -> bool: return stamp.state == Crusher.State.REST, 200)
	await jump()
	await drift_to(702.6, -107)
	while not interrupted() and stamp.state != Crusher.State.IDLE:
		var back := crusher_back(stamp)
		var want := 702.8 if back > -115.4 else 697.4
		if back < -122.6:
			want = 702.6
		if back < -131.0 and player().is_on_floor() and clear_run(703.6, 1, Vector2(712, -135)):
			break
		if player().is_on_floor() and lamp_about_to_hit():
			await jump()
		if player().is_on_floor() and absf(cell().x - want) > 0.4:
			hold(signi(roundi((want - cell().x) * 10)))
		else:
			hold(0)
		await step()
		release_jump_after_the_peak()
	return await hop_past(703.6, 1, Vector2(712, -135), 710, 715) or fail("weight: jump to the sill")


func lamp_about_to_hit() -> bool:
	for ball: Pendulum in all_of("Pendulum"):
		if absf(ball.global_position.x / T - 700.5) < 1.0:
			for ahead in range(9, 16):
				if touches(ball, ahead, cell(), 0.2):
					return true
	return false


## draws the leapers up the west ledges, then swings over to where they slept
func play_stair() -> bool:
	await stand_at(712.0)
	var rope: Rope = nearest("Rope", Vector2(736, -159))
	await run_and_jump_at(719.2, 1)
	await drift_to(724.0, -139)
	await go(726.3)
	await run_and_jump_at(724.4, -1)
	await drift_to(716.0, -143)
	await stand_at(715.5)
	await run_and_jump_at(718.2, 1)
	await drift_to(724.5, -147)
	await run_and_jump_at(728.2, 1)
	if not await grab(rope, 90):
		return fail("staircase: catch the rope")
	await pump_and_let_go(rope, 2, 42.0)
	if not await until_landed(-147, 749, 758, 150):
		return fail("staircase: land past the leapers")
	await run_to(755.5, 1)
	await stop()
	if not await climb_shaft(-164.5, 1, -1):
		return fail("staircase: up the shaft")
	hold(-1)
	return await until(func() -> bool: return player().is_on_floor(), 90)


## walks to x without stopping dead on it
func go(x: float, frames := 120) -> void:
	for i in frames:
		var dx := x - cell().x
		var v := player().velocity.x / T
		if absf(dx) < 0.25 and absf(v) < 1.5:
			break
		hold(0 if absf(dx) < v * v / 375.0 + 0.1 and v * dx > 0.0 else signi(roundi(dx * 20.0)))
		await step()
		release_jump_after_the_peak()
		if interrupted():
			break
	hold(0)
