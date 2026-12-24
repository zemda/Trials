extends "res://tests/routes/level12_storm.gd"
## Level 12 from the mouth of the mountain to the hole the breath whistles through.


## there with the right gust, back above it with the left one
func play_lee() -> bool:
	if not await stand_at(583.0) or not await storm_reaches(4.9):
		return false
	await leave_the_ground(1)
	if not await sail_to_the_floor(1, 31.0, 618.0, 635.0):
		return false
	return await climb_the_lee_shaft() and await cross_the_thorn_roof()


func climb_the_lee_shaft() -> bool:
	if not await stand_at(634.0):
		return fail("missed the shaft")
	hold(1)
	return await climb_out(1, 17.0, 636.0, 641.0)


## over the hole in the thorn roof he drops like a stone
func cross_the_thorn_roof() -> bool:
	if not await stand_at(638.0) or not await storm_reaches(4.8):
		return false
	if not await run_and_jump_at(641.0, 1):
		return false
	await until(func() -> bool: return player().velocity.y > -20.0, 60)
	await dash(1)
	await wait(9)
	if not await sail(1, past(677.0, 1)):
		return fail("the gust was too short")
	release("move_up")
	hold(0)
	await slam()
	return await until(grounded, 120) and landed_on(32.0, 671.0) or fail("missed the hole")


## past the thorns of the right wall in one dash
func climb_out_of_the_chamber() -> bool:
	if not await stand_at(690.6):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -20.0, 60)
	await dash(0, -1)
	press("move_up")
	await wait(9)
	hold(-1)
	await until(func() -> bool: return player().is_on_wall_only(), 30)
	return await climb_out(1, 18.0, 693.0, 699.0)


func fly_through_the_window() -> bool:
	if not await stand_at(698.6) or not await storm_reaches(4.8):
		return false
	await leave_the_ground(1)
	return await sail_to_the_floor(1, 25.0, 735.0, 746.0, [Vector2(699, 18), Vector2(712, 20.6), Vector2(720, 20.8), Vector2(740, 20)])


func ride_home_on_the_left_gust() -> bool:
	if not await stand_at(745.0):
		return false
	hold(1)
	await jump()
	await until(func() -> bool: return cell().x > 746.8 and player().velocity.y > 0.0, 60)
	hold(0)
	await slam()
	await until(func() -> bool: return cell().y < 12.0, 60)
	if not await sail_to_the_floor(-1, 2.0, 735.0, 743.0):
		return false
	if not await stand_at(736.0) or not await storm_reaches(2.4, 0.8):
		return false
	await leave_the_ground(-1)
	return await sail_to_the_floor(-1, 3.0, 689.5, 699.6)


## under the lip of the shaft with a short hop
func climb_to_the_masts() -> bool:
	if not await stand_at(692.0) or not await storm_reaches(2.6):
		return false
	hold(-1)
	await until(past(690.8, -1), 60)
	await leave_the_ground(-1)
	if not await sail(-1, func() -> bool: return cell().x < 680.7, [Vector2(690, 1.4), Vector2(681, 1.2)]):
		return fail("missed the shaft to the masts")
	release("move_up")
	await dash(0, -1)
	await wait(12)
	hold(-1)
	await until(func() -> bool: return player().is_on_wall_only(), 60)
	return await climb_out(-1, -15.0, 671.0, 680.0)


## holds on to a mast as soon as it is in reach
func catch_the_mast(mast: Rope) -> bool:
	for i in 90:
		if i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		press("move_up")
		steer(mast.global_position.x / T)
		await step()
		if mast.is_held() or interrupted():
			break
	release("attach_rope")
	release("move_up")
	return mast.is_held() or fail("missed the mast at %.0f" % (mast.global_position.x / T))


func climb_the_mast(mast: Rope, held: float, at: float) -> bool:
	return (await climb(mast, held) and await storm_reaches(at)) or fail("lost the mast at %.0f" % (mast.global_position.x / T))


## each mast, the thorns on the wall behind it and the row he passes the tooth on
const MASTS := [[656.0, -37.0, -37.3], [618.0, -36.0, -35.4], [580.0, -36.0, -34.4]]


func play_masts() -> bool:
	var masts: Array[Rope] = []
	for mast: Array in MASTS:
		masts.append(nearest("Rope", Vector2(mast[0], -46.0)))
	if not await stand_at(672.0) or not await storm_reaches(3.9):
		return false
	await leave_the_ground(-1)
	await until(func() -> bool: return player().velocity.y > -20.0, 60)
	await dash(-1, -1)
	await wait(9)
	if not await catch_the_mast(masts[0]):
		return false
	for i in 2:
		if not await climb_the_mast(masts[i], 60.0 + 52.0 * i, 2.5):
			return false
		await jump_off_rope(-1)
		if not await over_the_wall_and_under_the_tooth(MASTS[i][0], MASTS[i][1], MASTS[i][2]) or not await catch_the_mast(masts[i + 1]):
			return false
	if not await climb_the_mast(masts[2], 114.0, 2.5):
		return false
	await jump_off_rope(-1)
	if not await over_the_wall_and_under_the_tooth(MASTS[2][0], MASTS[2][1], MASTS[2][2]):
		return false
	return await sail_to_the_floor(-1, -19.0, 517.0, 541.0)


func over_the_wall_and_under_the_tooth(mast_x: float, wall: float, tooth: float) -> bool:
	await sail(-1, past(mast_x - 8.0, -1), [Vector2(mast_x, wall - 5.0), Vector2(mast_x - 9, wall - 2.7), Vector2(mast_x - 17, wall - 2)])
	if not await sail(1, past(mast_x - 16.6, -1)):
		return fail("the wall behind the mast at %.0f" % mast_x)
	release("move_up")
	for i in 90:
		await step()
		if caught() > tooth or interrupted():
			break
	return await sail(-1, past(mast_x - 29.0, -1))


## pads that stand on the way up: x, row, whether to slam, and the window of the storm to leave them in
const PADS := [[534.5, -36.0, true, 2.0, 3.3], [502.5, -52.0, false, 4.6, 0.8], [534.5, -59.0, true, 2.0, 3.3], [507.5, -77.0, true, 4.6, 0.8],
	[534.5, -101.0, true, 2.0, 3.3], [502.5, -117.0, true, 4.6, 0.8], [534.5, -133.0, true, 2.0, 3.6], [516.5, -152.0, true, 4.0, 1.5]]


func play_ball() -> bool:
	if not await stand_at(507.0):
		return false
	await jump()
	if not await bounce_on([503.5, -20.0, true, 4.6, 0.8]):
		return false
	for i in PADS.size():
		if not await cross_to(PADS[i]) or not await bounce_on(PADS[i]):
			return fail("pad %d %s" % [i + 1, failure])
	return await sail_to_the_floor(1, -171.0, 533.0, 542.0)


## glides over; what is missing in height the dash gives, a crystal on the way gives it again
func cross_to(pad: Array) -> bool:
	for i in 260:
		var short: bool = absf(cell().x - pad[0]) < 5.0 and cell().y > pad[1] - 1.0 and player().velocity.y > 0.0
		if absf(ahead() - pad[0]) < 1.3 and cell().y < pad[1] - 0.5:
			return true
		steer(pad[0])
		if short and player().abilities.is_dash_charged():
			await dash(0, -1)
			await wait(9)
			continue
		if player().velocity.y > -60.0:
			press("move_up")
		else:
			release("move_up")
		await step()
		if interrupted():
			return false
	return fail("never came near")


## bounces on one pad until the storm is right, hangs on the cloak above it when it is nearly so
func bounce_on(pad: Array) -> bool:
	var slammed := false
	var springs := springs_by(pad[0], pad[1])
	for i in 900:
		var aim := nearest_to(ahead(), springs)
		steer(aim)
		var height: float = cell().y - pad[1]
		var speed := player().velocity.y
		if speed < -450.0:
			if slammed == pad[2] and fposmod(storm() - pad[3], 5.2) <= fposmod(pad[4] - pad[3], 5.2):
				return await until(func() -> bool: return not grounded(), 10)
		elif speed > -60.0:
			var early := fposmod(pad[3] - storm(), 5.2)
			var wind := player().wind.air_speed
			var upwind: bool = absf(wind) < 60.0 or (cell().x - aim) * signf(wind) < -1.0
			if upwind and early < 1.4 and early > (0.15 if pad[2] else sqrt(maxf(-height, 0.0) * 2.0 * T / 980.0)):
				press("move_up")
			else:
				release("move_up")
				if pad[2] and height > -9.0 and height < -0.8 and absf(ahead(1.0) - aim) < 0.6:
					slammed = true
					await slam()
					await until(func() -> bool: return player().velocity.y < -450.0 or grounded(), 60)
					continue
		await step()
		if interrupted() or height > 3.0:
			return fail("fell past the pad")
	return fail("the storm never fits")
