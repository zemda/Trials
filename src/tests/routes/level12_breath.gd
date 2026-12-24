extends "res://tests/routes/level12_doors.gd"
## Level 12 up the breath of the mountain, through its flute and the slanted nest above it.


## rides the gust up in the lane at `lane`, turns over the cornice and drops on it
func perch(lane: float, x: float, row: float, half := 1.6) -> bool:
	for i in 400:
		if cell().y > row - 1.2:
			press("move_up")
			steer(lane)
		else:
			steer(x)
			keep_to(row - 3.0)
			if absf(cell().x - x) < half and gust() != 1:
				release("move_up")
		await step()
		if interrupted():
			return false
		if i > 6 and grounded() and absf(cell().y - row) < 0.6:
			release("move_up")
			await stop()
			return true
	return fail("no footing on row %.0f" % row)


## over to the other cornice while the storm blows down
func hop_across(x: float, row: float, from: float) -> bool:
	if not await storm_reaches(from, 0.8):
		return false
	var direction := 1 if x > cell().x else -1
	await run_and_jump_at(cell().x + direction * 1.2, direction)
	await until(func() -> bool: return player().velocity.y > -40.0, 40)
	if absf(cell().x - x) > 6.0:
		await dart(direction)
		await wait(9)
	return await steer_to(x, row, x - 2.5, x + 2.5) or fail("the cornice of row %.0f" % row)


func play_breath() -> bool:
	if not await stand_at(830.0) or not await storm_reaches(5.1):
		return false
	await leave_the_ground(1)
	if not await perch(840.0, 836.0, -96.0) or not await hop_across(851.0, -97.0, 3.4):
		return false
	if not await storm_reaches(5.1):
		return false
	await leave_the_ground(-1)
	if not await perch(846.8, 851.0, -118.0) or not await hop_across(837.0, -119.0, 3.4):
		return false
	if not await storm_reaches(5.1):
		return false
	await leave_the_ground(1)
	await sail(1, past(840.8, 1))
	for i in 200:
		press("move_up")
		steer(841.0)
		await step()
		if cell().y < -141.2 or interrupted():
			break
	await dart(-1)
	await wait(9)
	return await sail_to_the_floor(-1, -140.0, 819.0, 832.0, [Vector2(841, -142.6), Vector2(819, -142.6)])


func play_flute() -> bool:
	if not await stand_at(818.8) or not await storm_reaches(5.0):
		return false
	await leave_the_ground(-1)
	if not await sail_to_the_floor(-1, -140.0, 783.0, 788.0, [Vector2(818, -144), Vector2(800, -147.8), Vector2(786, -143.6)]):
		return fail("the first flight")
	if not await stand_at(767.1) or not await storm_reaches(1.95, 0.3) or not await run_and_jump_at(766.2, -1):
		return fail("no hop over the thorns")
	await until(func() -> bool: return player().velocity.y > 0.0, 40)
	press("move_up")
	await wait(2)
	if not await drop_over(755.8, -140.0, 753.6, 757.4):
		return fail("the thorns under the low ceiling")
	if not await stand_at(753.4) or not await storm_reaches(5.0):
		return false
	await leave_the_ground(-1)
	var slalom: Array[Vector2] = [Vector2(753, -143.6), Vector2(744, -143.5), Vector2(739, -143.7), Vector2(734, -145), Vector2(728, -145.4), Vector2(721, -143)]
	await sail_and_dart(-1, 721.0, slalom)
	return await sail_to_the_floor(-1, -140.0, 712.0, 722.0, slalom) or fail("the second flight")


func play_upper_flute() -> bool:
	if not await stand_at(706.0) or not await storm_reaches(4.9):
		return false
	await jump()
	if not await slam_on_spring(703.5, -141.0):
		return false
	if not await sail_to_the_floor(1, -157.0, 708.0, 716.0):
		return fail("the bend of the flute")
	if not await stand_at(715.0) or not await storm_reaches(4.7):
		return false
	await leave_the_ground(1)
	await sail(1, past(739.0, 1), [Vector2(715, -160), Vector2(746, -160)])
	await dart(1)
	await wait(9)
	if not await sail_to_the_floor(1, -157.0, 746.0, 752.0, [Vector2(715, -160), Vector2(746, -160)]):
		return fail("the third flight")
	for edge: float in [749.0, 764.4]:
		if not await stand_at(edge - 1.4) or not await storm_reaches(4.45) or not await run_and_jump_at(edge, 1):
			return false
		await until(func() -> bool: return player().velocity.y > -40.0, 40)
		await dart(1)
		await wait(9)
		if not await drop_over(edge + 12.4, -157.0, edge + 13.0, edge + 18.0):
			return fail("the long thorns after %.0f" % edge)
	if not await stand_at(780.4) or not await storm_reaches(5.0):
		return false
	await leave_the_ground(1)
	var slalom: Array[Vector2] = [Vector2(782, -160.2), Vector2(793, -160.2), Vector2(799, -161.6), Vector2(816, -161)]
	await sail_and_dart(1, 814.0, slalom)
	return await sail_to_the_floor(1, -157.0, 814.6, 819.0, slalom) or fail("the fourth flight")


## the first tunnel falls away before him, the second climbs
func play_nest() -> bool:
	if not await stand_at(817.6):
		return false
	hold(1)
	await jump()
	if not await slam_on_spring(819.5, -158.0):
		return false
	if not await sail_to_the_floor(-1, -177.0, 811.0, 818.0):
		return fail("the mouth of the nest")
	if not await stand_at(812.0) or not await storm_reaches(4.95):
		return false
	await leave_the_ground(-1)
	await sail(-1, past(785.5, -1), [Vector2(811, -181), Vector2(804, -179.9), Vector2(798, -179), Vector2(791, -178), Vector2(785, -177)])
	await dart(-1)
	await wait(9)
	if not await sail_to_the_floor(-1, -172.0, 773.0, 779.0, [Vector2(785, -177), Vector2(778, -176)]):
		return fail("the falling tunnel")
	if not await stand_at(774.0):
		return false
	await jump()
	if not await slam_on_spring(772.5, -173.0):
		return false
	if not await sail_to_the_floor(1, -189.0, 775.0, 782.0):
		return fail("the bend of the nest")
	if not await stand_at(775.8) or not await storm_reaches(4.75) or not await run_to(777.8, 1):
		return false
	await leave_the_ground(1)
	var slope: Array[Vector2] = [Vector2(781, -192.4), Vector2(788, -192.9), Vector2(795, -194), Vector2(801, -194.4), Vector2(803, -195.6), Vector2(806, -196.8), Vector2(815, -197.2)]
	await sail_and_dart(1, 815.0, slope)
	if not await sail_to_the_floor(1, -194.0, 815.0, 825.0, slope):
		return fail("the climbing tunnel")
	hold(1)
	await until(past(825.6, 1), 90)
	for i in 300:
		steer(826.0 if cell().y < -165.0 else 830.0)
		await step()
		if grounded() and cell().y > -160.0 or interrupted():
			break
	return landed_on(-157.0, 825.0)


func play_upper_breath() -> bool:
	if not await stand_at(836.6) or not await storm_reaches(4.8):
		return false
	await leave_the_ground(1)
	for i in 200:
		press("move_up")
		steer(839.6)
		await step()
		if cell().y < -177.0 or interrupted():
			break
	if not await bounce_on([836.5, -173.0, true, 4.5, 0.7]):
		return false
	for i in 300:
		if player().velocity.y > -200.0:
			press("move_up")
		steer(839.5 if cell().y > -186.0 else 846.0)
		await step()
		if cell().y < -213.2 or interrupted():
			break
	if not await sail_to_the_floor(1, -212.0, 851.0, 858.0):
		return fail("the last cornice")
	await jump()
	if not await slam_on_spring(858.5, -213.0):
		return false
	return await sail_to_the_floor(-1, -226.0, 847.0, 855.0) or fail("the end of the breath")
