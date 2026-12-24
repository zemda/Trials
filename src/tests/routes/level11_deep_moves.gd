extends "res://tests/routes/level11_down_moves.gd"
## Level 11 under the beast: from the plumb line down to the shot back up.


func gate(x: float, row: float) -> SwitchBarrier:
	return nearest("SwitchBarrier", Vector2(x, row)) as SwitchBarrier


func opened(barrier: SwitchBarrier, frames := 400) -> bool:
	return await until(func() -> bool: return barrier.is_open(), frames)


## steps under the icicle and out again until its fall has opened the gate
func lure(x_in: float, x_out: float, barrier: SwitchBarrier) -> bool:
	for i in 5:
		if await opened(barrier, 40):
			return true
		await stand_at(x_in)
		await wait(4)
		await stand_at(x_out)
		if interrupted():
			return false
	return await opened(barrier, 60)


func hop_left(x: float, key: int) -> bool:
	press("move_up")
	await wait(key)
	release("move_up")
	return await until(func() -> bool: return player().is_on_floor() and cell().x < x, 90)


## room 8: the ice rings three bells, the last one while he runs
func play_plumb_line() -> bool:
	await run_to(338.0, -1)
	await stand_at(336.6)
	await run_to(335.2, -1)
	hold(1)
	await until(func() -> bool: return cell().x > 336.6, 60)
	hold(0)
	await wait(30)
	await stand_at(334.6)
	await smash(5)
	await until(func() -> bool: return cell().y > 59.0, 60)
	hold(1)
	if not await fall(66):
		return fail("plumb: down")
	if not await lure(335.8, 336.8, gate(330, 64)):
		return fail("plumb: first bell")
	await run_and_jump_at(336.4, -1)
	await run_and_jump_at(321.6, -1)
	await until(func() -> bool: return player().is_on_floor() and cell().x < 318.0, 60)
	await stand_at(309.5)
	await smash(5)
	await fall(73)
	await run_to(316.6, 1)
	press("move_up")
	await until(func() -> bool: return cell().x > 317.9, 60)
	release("move_up")
	hold(0)
	await slam_held()
	if not await until(func() -> bool: return player().velocity.y < -500.0, 60):
		return fail("plumb: the spring")
	await until(func() -> bool: return cell().y < 60.0, 60)
	await land_at(315.0)
	await run_to(310.4, -1)
	hold(0)
	await smash(5)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y > 72.0, 90):
		return fail("plumb: through both floors")
	await run_to(307.0, -1)
	hold(0)
	if not await lure(308.4, 306.8, gate(301, 72)):
		return fail("plumb: second bell")
	await run_to(299.6, -1)
	if not await hop_left(296.0, 5):
		return fail("plumb: over the slot")
	await run_to(291.9, -1)
	if not await hop_left(283.0, 20) or not await run_to(277.8, -1):
		return fail("plumb: first spikes")
	if not await hop_left(273.0, 7):
		return fail("plumb: second spikes")
	return await run_to(264.6, -1, 200) or fail("plumb: the gate")


## room 9: both lanes in both directions, past the echoes of himself
func play_against_myself() -> bool:
	await run_and_jump_at(243.8, -1)
	await until(func() -> bool: return player().is_on_floor() and cell().y > 72.5 and cell().x < 239.6, 90)
	await run_and_jump_at(231.2, -1)
	await until(func() -> bool: return player().is_on_floor() and cell().x < 222.0, 90)
	await run_and_jump_at(217.4, -1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 213.4, 90):
		return fail("echoes: the upper lane")
	await run_to(174.4, -1)
	await stand_at(173.8)
	await run_to(221.0, 1)
	press("move_up")
	await until(func() -> bool: return player().is_on_floor() and cell().x > 230.4, 90)
	release("move_up")
	await run_and_jump_at(237.6, 1)
	await until(func() -> bool: return player().is_on_floor() and cell().x > 242.4, 90)
	await run_to(257.4, 1)
	hold(0)
	return await fall(88) or fail("echoes: down behind the lid")


## room 10: the rams jump into the pits where their backs are needed
func play_fetch_the_step() -> bool:
	_ram = ram_at(248, 87)
	await stand_at(258.6)
	if not await over_the_ram():
		return false
	await run_to(270.2, 1)
	press("move_up")
	if not await slam_on(_ram):
		return fail("fetch: first bounce")
	await land_at(287.0)
	if cell().y > 88.4:
		return fail("fetch: the ledge")
	_ram = ram_at(320, 87)
	await stand_at(296.0)
	await until(func() -> bool: return ram_is(&"CHARGE"), 300)
	await run_to(298.4, 1)
	await land_at(307.5)
	await stand_at(308.0)
	if not await over_the_ram():
		return false
	await until(func() -> bool: return player().is_on_floor(), 60)
	await until(func() -> bool: return ram_is(&"STUN"), 60)
	press("move_up")
	await wait(2)
	if not await slam_on(_ram, 80):
		return fail("fetch: second bounce")
	await land_at(314.6)
	if cell().y > 88.4:
		return fail("fetch: out of the pit")
	await run_to(324.6, 1)
	return await fall(92) or fail("fetch: the flag")


## runs that way and jumps at each column of `hops` (column, ticks of the key)
func run_the_lane(direction: int, hops: Array[Vector2]) -> bool:
	hold(direction)
	for hop: Vector2 in hops:
		if not await until(func() -> bool: return (cell().x - hop.x) * direction >= 0.0, 600):
			return fail("hunt: stopped before %d" % hop.x)
		press("move_up")
		await wait(int(hop.y))
		release("move_up")
		if interrupted():
			return fail("hunt: caught at %d" % hop.x)
	return true


## room 11: hunted down the lane and back over the sleeper
func play_hunt() -> bool:
	await stand_at(327.5)
	await smash(5)
	if not await fall(112):
		return fail("hunt: into the lane")
	if not await run_the_lane(-1, [Vector2(323.4, 6), Vector2(307.5, 22), Vector2(296.4, 6), Vector2(273.5, 22), Vector2(237.0, 24)]):
		return false
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 232.2, 60):
		return fail("hunt: up on the ledge")
	await until(func() -> bool: return cell().x < 230.2, 60)
	if not await run_the_lane(1, [Vector2(231.3, 16), Vector2(264.5, 22), Vector2(298.5, 22), Vector2(331.6, 24)]):
		return false
	if not await until(func() -> bool: return player().velocity.y < -600.0, 60):
		return fail("hunt: the spring")
	hold(0)
	await until(func() -> bool: return cell().y < 91.6, 90)
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor(), 90):
		return fail("hunt: up")
	return await run_to(355.5, 1, 300) or fail("hunt: to the pack")


## lets the hound lunge, slams on it in the air and takes the bounce to the storey above
func up_the_hound(hound: Hound, from: float, to: float, row: float) -> bool:
	for attempt_number in 3:
		await stand_at(from)
		for i in 400:
			if is_in(hound, &"CROUCH") and absf(hound.global_position.x / T - cell().x) < 3.6:
				break
			await step()
		await wait(3)
		var landing := cell().x + 2.1 * signf(cell().x - hound.global_position.x / T)
		press("move_up")
		for i in 46:
			var x := hound.global_position.x / T
			steer(landing if i < 16 else x)
			await step()
			if i > 20 and absf(hound.global_position.x / T - cell().x) < 0.7 and absf(hound.velocity.x) < 160.0:
				break
		release("move_up")
		hold(0)
		await slam_held()
		press("move_up")
		var up := false
		for i in 40:
			if player().velocity.y < -390.0:
				up = true
				break
			await step()
		if not up:
			continue
		var under_the_edge := to - 1.5 * signf(to - cell().x)
		for i in 60:
			if cell().y < row - 0.1 or player().velocity.y > 0.0:
				break
			steer(under_the_edge)
			await step()
		await land_at(to)
		if interrupted():
			return false
		if cell().y < row + 0.4:
			return true
	return false


## room 12: three storeys, a hound in the air is the step
func play_pack_ladder() -> bool:
	if not await up_the_hound(nearest("Hound", Vector2(384, 91)) as Hound, 377.0, 378.7, 85):
		return fail("pack: first storey")
	var second := nearest("Hound", Vector2(395, 84)) as Hound
	await run_to(380.0, 1)
	if not await up_the_hound(second, 387.4, 381.3, 79):
		return fail("pack: second storey")
	await run_to(365.0, -1)
	return await up_the_hound(nearest("Hound", Vector2(356, 78)) as Hound, 373.5, 376.7, 73) or fail("pack: third storey")


## room 13: beats out the order of the gates, then runs to the beat of the echo
func play_drum() -> bool:
	await stand_at(380.0)
	await run_and_jump_at(376.3, -1)
	await until(func() -> bool: return player().is_on_floor() and cell().x < 368.0, 60)
	await run_to(355.4, -1)
	for plate: float in [362.9, 359.2, 366.6]:
		await stand_at(plate)
		await wait(26)
	await run_and_jump_at(367.2, 1)
	await until(func() -> bool: return player().is_on_floor() and cell().x > 372.0, 60)
	for x: float in [377.0, 384.0, 391.0]:
		await run_to(x - 0.7, 1)
		hold(0)
		if not await opened(gate(x, 71), 300):
			return fail("drum: gate %d" % x)
		await run_to(x + 1.6, 1)
	await run_to(396.6, 1)
	return deaths == 0 and cell().x > 396.0


## room 14: a herd put to sleep, each on its own plate
func play_sleepers() -> bool:
	_ram = ram_at(420, 77)
	await run_to(398.6, 1)
	hold(0)
	await fall(78)
	await stand_at(406.0)
	if not await over_the_ram():
		return false
	await run_to(448.0, 1)
	var last := gate(451, 93)
	_ram = ram_at(494, 78)
	await run_to(454.0, 1)
	await stand_at(460.0)
	if not await over_the_ram():
		return false
	await stand_at(463.5)
	await smash(5)
	await fall(87)
	_ram = ram_at(455, 86)
	if not await over_the_ram():
		return false
	_ram = ram_at(495, 86)
	await until(func() -> bool: return player().is_on_floor(), 60)
	if not ram_is(&"STUN") and rx() > cell().x and not await over_the_ram():
		return false
	await until(func() -> bool: return player().is_on_floor(), 60)
	await stand_at(475.5)
	await smash(5)
	await fall(95)
	_ram = ram_at(455, 94)
	if not await over_the_ram():
		return false
	await until(func() -> bool: return player().is_on_floor(), 60)
	await run_to(454.0, -1)
	if not last.is_open():
		return fail("sleepers: not all four asleep")
	await run_to(450.0, -1, 120)
	return deaths == 0 and cell().x < 450.5


## room 15: a quiet way down
func play_way_in() -> bool:
	await run_to(442.4, -1)
	hold(0)
	await fall(101)
	await run_to(468.6, 1)
	press("move_up")
	await until(func() -> bool: return cell().x > 470.5, 60)
	release("move_up")
	return deaths == 0


## Variant, a dead ram is freed and a typed argument refuses that
func gone(ram: Variant) -> bool:
	return not is_instance_valid(ram) or (ram as Ram).is_queued_for_deletion() or is_in(ram as Ram, &"DEAD")


## room 16: the two rams have to die, by the ice
func play_cull() -> bool:
	var first := ram_at(489, 99)
	var second := ram_at(494, 109)
	await run_to(475.4, 1)
	hold(0)
	if not await until(func() -> bool: return is_in(first, &"CHARGE"), 200):
		return fail("cull: the first does not come")
	await run_to(478.3, 1)
	await stand_at(475.6)
	if not await until(func() -> bool: return gone(first), 60):
		return fail("cull: the first lives")
	await run_to(494.0, 1)
	await stand_at(496.0)
	await smash(5)
	await stand_at(494.6)
	await run_to(495.8, 1)
	if not await jump_over_to(499.0, 1, 6):
		return fail("cull: over the hole")
	await stand_at(499.0)
	await smash(5)
	await stand_at(500.6)
	if not gone(second):
		var under := func() -> bool:
			var x := second.global_position.x / T
			return x > 492.6 and x < 494.0 and second.velocity.x > 0.0
		if not await until(under, 500):
			return fail("cull: the second walks elsewhere")
		await run_to(499.4, -1)
		press("move_up")
		await wait(6)
		release("move_up")
		await until(func() -> bool: return player().is_on_floor() and cell().x < 496.0, 60)
		hold(0)
		if not await until(func() -> bool: return gone(second), 90):
			return fail("cull: the second lives")
	await run_to(496.8)
	hold(0)
	if not await fall(110):
		return fail("cull: down")
	return await stand_at(499.6) or fail("cull: bottom")


func on_spring() -> bool:
	return await until(func() -> bool: return player().velocity.y < -500.0, 90)


## room 18: a step on the spring, a slam on it, then a step that must stay one
func play_two_weights() -> bool:
	await run_to(501.0, 1)
	press("move_up")
	await until(func() -> bool: return cell().x > 503.2, 40)
	release("move_up")
	await run_to(507.4, 1)
	if not await on_spring():
		return fail("weights: first spring")
	var first_ledge := func() -> bool:
		hold(1)
		return player().is_on_floor() and cell().x > 511.8
	if not await until(first_ledge, 120):
		return fail("weights: first ledge")
	await run_to(516.6, 1)
	await until(func() -> bool: return cell().x > 519.4, 60)
	hold(0)
	await slam_held()
	if not await on_spring():
		return fail("weights: second spring")
	var second_ledge := func() -> bool:
		steer(522.8 if cell().y > 80.5 else 526.0)
		return player().is_on_floor() and cell().x > 523.8
	if not await until(second_ledge, 150) or cell().y > 83.0:
		return fail("weights: second ledge")
	hold(1)
	if not await on_spring():
		return fail("weights: third spring")
	if not await until(func() -> bool: return player().is_on_floor() and cell().x > 552.0, 200):
		return fail("weights: the long flight")
	await stand_at(559.5)
	await smash(5)
	await fall(109)
	for x: float in [547.6, 537.6]:
		await run_to(x, -1)
		press("move_up")
		await wait(12)
		release("move_up")
	await run_to(514.0, -1)
	return await run_to(451.0, -1, 500) or fail("weights: back to the bar")


## room 17: one ram breaks three walls, carries him over the spikes and throws him to the last plate
func play_pair() -> bool:
	_ram = ram_at(449, 113)
	await run_to(438.8, -1)
	hold(0)
	await fall(114)
	await stand_at(430.0)
	if not await over_the_ram():
		return false
	await until(func() -> bool: return player().is_on_floor(), 60)
	await stand_at(425.5)
	await until(func() -> bool: return _ram.global_position.y / T > 119.0, 300)
	await smash(5)
	await fall(122)
	await until(func() -> bool: return ram_is(&"WINDUP"), 200)
	await stand_at(424.0)
	if not await until(func() -> bool: return rx() > 427.0, 300):
		return fail("pair: it does not run over the pit")
	await wait(4)
	press("move_up")
	await wait(4)
	hold(1)
	await until(func() -> bool: return cell().x > 425.6, 60)
	release("move_up")
	await until(func() -> bool: return _ram.global_position.y / T > 129.0, 300)
	await stand_at(436.5)
	await smash(5)
	await until(func() -> bool: return cell().y > 124.0, 60)
	hold(-1)
	await fall(131)
	await stand_at(435.0)
	for i in 400:
		if ram_is(&"CHARGE") and _ram.velocity.x < -100.0:
			break
		await step()
	press("move_up")
	for i in 70:
		if player().velocity.y > 60.0 and absf(rx() - cell().x) < 5.0:
			steer(rx() - 0.4)
		else:
			hold(0)
		await step()
		release_jump_after_the_peak()
		if interrupted() or i > 8 and player().is_on_floor():
			break
	hold(0)
	if deaths > 0 or not await until(func() -> bool: return rx() < 365.0, 600):
		return fail("pair: aboard over the spikes")
	press("move_up")
	hold(-1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 361.0, 90):
		return fail("pair: off behind the spikes")
	release("move_up")
	await run_to(354.6, -1)
	hold(0)
	await fall(131)
	await run_to(351.0, -1)
	press("move_up")
	if not await slam_on(_ram):
		return fail("pair: bounce off the sleeper")
	await land_at(347.9)
	if cell().y > 123.3:
		return fail("pair: the ledge in the foot")
	await stand_at(347.8)
	await wait(12)
	return deaths == 0


## a slam on the spring throws him through every lid to the exit
func play_shot() -> bool:
	hold(1)
	press("move_up")
	await until(func() -> bool: return cell().x > 349.0, 40)
	hold(0)
	release("move_up")
	await slam_held()
	if not await until(func() -> bool: return player().velocity.y < -900.0, 60):
		return fail("shot: the spring")
	for i in 200:
		await step()
		if interrupted() or player().velocity.y > -60.0:
			break
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor(), 200):
		return fail("shot: up at the top")
	await until(func() -> bool: return cell().x > 360.8, 200)
	hold(1)
	await until(func() -> bool: return false, 120)
	return deaths == 0
