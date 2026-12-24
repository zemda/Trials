extends "res://tests/routes/level12_breath.gd"
## Level 12 against the gale, up the crown and through his own shadow to the gate.

const STONES := [[838.4, -226.0], [827.4, -229.0], [817.4, -229.0], [807.4, -232.0], [797.4, -229.0], [786.4, -232.0]]
## the spring in each well, a dash from above it reaches the next one
const WELLS := [727.5, 718.5, 709.5, 700.5, 691.5]


## the wind never touches a dash, the glide is its sail
func gale_leap(edge: float) -> bool:
	if not await run_to(edge, -1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -200.0, 60)
	await dart(-1)
	await wait(3)
	return await until(func() -> bool: return absf(player().velocity.x) < 300.0, 14)


func play_gale() -> bool:
	var edge := 847.4
	for stone: Array in STONES:
		if stone[0] < 826.0 and stone[0] > 815.0:
			while not await blade_will_clear(822.0, -233.6, 25) and not interrupted():
				hold(0)
		if not await gale_leap(edge) or not await slam_on_stone(stone):
			return fail("the stone at %.0f" % stone[0])
		await stand_at(stone[0])
		edge = stone[0] - 1.4
	return await dash_along_the_crystals(edge) and await play_wells() and await walk_to_the_checkpoint()


func slam_on_stone(stone: Array) -> bool:
	for i in 90:
		steer(stone[0])
		if absf(cell().x - stone[0]) < 1.7 and cell().y < stone[1] - 1.0:
			await slam()
			await until(grounded, 60)
		if grounded():
			break
		await step()
	return landed_on(stone[1], stone[0] - 2.0, stone[0] + 2.0)


## whether the blade at `x` stands clear of the rows around `row` once he gets there
func blade_will_clear(x: float, row: float, ticks: int) -> bool:
	var saw: RailSaw = nearest("RailSaw", Vector2(x, row))
	var top := minf(saw.to_global(saw.points[0]).y, saw.to_global(saw.points[1]).y) / T
	var length := saw.route_length() / T
	var before := saw.blade_position().y / T
	await step()
	var now := saw.blade_position().y / T
	return absf(top + pingpong(now - top + (now - before) * ticks, length) - row) > 3.1


func dash_along_the_crystals(edge: float) -> bool:
	if not await gale_leap(edge):
		return false
	for i in 5:
		hold(-1)
		if not await until(func() -> bool: return player().abilities.is_dash_charged(), 30):
			return fail("crystal %d" % (i + 1))
		await wait(3)
		await until(func() -> bool: return cell().y > -236.0 + i, 14)
		await dart(-1)
		await wait(9)
	return await steer_to(739.0, -229.0, 734.6, 743.4) or fail("the stone after the crystals")


func play_wells() -> bool:
	if not await gale_leap(738.0):
		return false
	for spring: float in WELLS:
		await slam()
		await until(func() -> bool: return grounded(), 60)
		if absf(cell().x - spring) > 0.6:
			await stop(6)
			if spring == 709.5:
				await until(func() -> bool: return fposmod(storm() - 1.5, 2.6) < 0.7, 200)
			await jump()
			if not await slam_on_spring(spring, -215.0, 6.0, true):
				return false
		for i in 60:
			steer(spring - 0.6)
			await step()
			if cell().y < -232.6 or interrupted():
				break
		await dart(-1)
		await wait(9)
	return await steer_to(683.0, -230.0, 674.0, 686.0) or fail("the lee behind the gale")


## the slam has him on the way up again
func slam_down() -> bool:
	await slam()
	await wait(4)
	if await until(func() -> bool: return player().velocity.y < -500.0, 60):
		await wait(8)
		return not interrupted()
	return fail("no spring at %.1f" % cell().x)


func play_lower_crown() -> bool:
	var low: Rope = nearest("Rope", Vector2(668.0, -259.0))
	var high: Rope = nearest("Rope", Vector2(658.0, -293.0))
	if not await stand_at(675.0) or not await storm_reaches(2.9):
		return false
	await leave_the_ground(-1)
	if not await cross_to([643.5, -228.0]) or not await bounce_on([643.5, -228.0, true, 4.4, 0.6]):
		return fail("the first pad of the crown")
	if not await sail(1, past(664.0, 1)) or not await catch_the_mast(low):
		return false
	if not await climb_the_mast(low, 40.0, 2.5):
		return false
	await jump_off_rope(-1)
	if not await cross_to([635.5, -258.0]) or not await bounce_on([635.5, -258.0, true, 4.6, 0.8]):
		return fail("the second pad of the crown")
	if not await sail(1, past(656.6, 1), [Vector2(634, -277.5), Vector2(660, -277)]) or not await catch_the_mast(high):
		return fail("the window")
	return await pass_the_blade_on_the_rope(high)


## lets go above the blade, slams and has the same rope again below it
func pass_the_blade_on_the_rope(rope: Rope) -> bool:
	hold(0)
	var blade: RailSaw = nearest("RailSaw", Vector2(658, -273))
	var gap := 0.0
	for i in 500:
		await step()
		var now := absf(blade.blade_position().x / T - cell().x)
		if now > 1.4 and now > gap and absf(cell().x - 658.5) < 1.0 and absf(player().velocity.x) < 60.0:
			break
		gap = now
	press("jump_off_rope")
	await step()
	release("jump_off_rope")
	await slam()
	await until(func() -> bool: return cell().y > -270.6, 60)
	for i in 30:
		if i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		await step()
		if rope.is_held() or interrupted():
			break
	release("attach_rope")
	if not rope.is_held():
		return fail("lost the rope below the blade")
	if not await climb(rope, 404.0) or not await storm_reaches(5.1):
		return false
	await until(func() -> bool: return player().velocity.x > 40.0 and storm() < 1.0, 60)
	await jump_off_rope(1)
	await until(func() -> bool: return player().velocity.y > 0.0, 40)
	for i in 90:
		steer(660.5)
		await step()
		if caught() > -266.5 - maxf(662.6 - cell().x, 0.0) * 0.3 or interrupted():
			break
	await sail(1, past(664.8, 1))
	await dash(1, -1)
	await wait(9)
	if not await sail_to_the_floor(1, -268.0, 676.0, 683.0) or not await stand_at(681.6) or not await storm_reaches(1.15):
		return fail("the ledge of the third pad")
	return true


func play_storey_floor() -> bool:
	await jump()
	if not await slam_on_spring(684.5, -269.0):
		return false
	for leap in 2:
		for i in 90:
			steer(681.5)
			await step()
			if (cell().y < -288.4 if leap == 0 else player().velocity.y > -160.0) or interrupted():
				break
		await dash(0, -1)
		await wait(9)
	await sail(-1, past(654.0, -1))
	await glide_until(func() -> bool:
		steer(641.0)
		return gust() == 0)
	if not await steer_to(632.0, -287.0, 626.0, 637.0) or not await stand_at(635.6) or not await storm_reaches(0.0):
		return fail("the stone of the storey")
	await leave_the_ground(1)
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	await dash(0, -1)
	await wait(9)
	return await sail_to_the_floor(1, -296.0, 655.0, 666.0) or fail("the lid")


func play_upper_crown() -> bool:
	if not await run_and_jump_at(662.0, 1) or not await steer_to(667.0, -298.0, 664.0, 669.0):
		return fail("the shelf")
	release("move_up")
	if not await stand_at(667.0) or not await storm_reaches(1.5):
		return false
	await jump()
	if not await bounce_on([671.5, -301.0, true, 1.8, 3.4]):
		return fail("the fourth pad of the crown")
	if not await cross_to([625.5, -322.0]) or not await bounce_on([625.5, -322.0, true, 4.4, 0.8]):
		return fail("the fifth pad of the crown")
	return await sail_to_the_floor(1, -338.0, 655.0, 676.0) or fail("the shoulder")


## his echo is half a beat behind him, so every way back lies at another height
func play_shadow() -> bool:
	if not await stand_at(674.0) or not await storm_reaches(3.7):
		return false
	if not await run_to(691.6, 1):
		return false
	await leave_the_ground(1)
	if not await sail(1, past(722.0, 1)):
		return fail("the way to the island")
	await hang_in_the_gust(-333.4, 736.0)
	if not await sail_to_the_floor(1, -332.0, 726.0, 737.0) or not await stand_at(727.0):
		return fail("the island")
	if not await storm_reaches(3.0, 1.0) or not await stand_at(736.6) or not await storm_reaches(4.9):
		return false
	await leave_the_ground(1)
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await dash(1, -1)
	await wait(9)
	if not await sail(1, past(774.6, 1)):
		return fail("the thorn roof")
	release("move_up")
	for i in 200:
		steer(777.4)
		if cell().y > -331.4 or (-328.9 - cell().y - maxf(player().velocity.y - 60.0, 0.0) / 160.0) / 3.75 < 3.2 - storm():
			press("move_up")
		else:
			release("move_up")
		await step()
		if cell().y > -330.0 or interrupted():
			break
	await sail(-1, func() -> bool: return cell().y > -327.0)
	await dart(-1)
	await wait(9)
	hold(-1)
	await until(past(746.8, -1), 40)
	await slam()
	if not await until(func() -> bool: return landed_on(-324.0, 744.0, 748.0), 40):
		return fail("the plate under the roof")
	if not await run_to(743.3, -1):
		return false
	hold(0)
	await until(func() -> bool: return player().velocity.x == 0.0, 20)
	await jump()
	await until(func() -> bool: return cell().y < -327.1, 30)
	for i in 60:
		steer(740.5)
		await step()
		if player().velocity.y < -400.0 and cell().y < -330.5:
			break
	if not await slam_down():
		return false
	if not await sail_to_the_floor(1, -338.0, 783.0, 790.0):
		return fail("the wall")
	await run_to(858.0, 1)
	return next_checkpoint_taken()
