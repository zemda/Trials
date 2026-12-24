extends "res://tests/routes/level12_inside.gd"
## Level 12 through the doors in the storm, down like a leaf and past the eye.

## shelves of the leaf: row, the gap in it, and the row below it he has to reach before he may cross
const LEAVES := [[-190.0, 667.0, 681.0, -187.8], [-177.0, 641.0, 652.0, -170.3], [-164.0, 667.0, 681.0, -161.8], [-151.0, 653.0, 664.0, -148.6],
	[-138.0, 641.0, 651.0, -135.8], [-125.0, 674.0, 681.0, -122.8], [-112.0, 641.0, 650.0, -106.6], [-99.0, 665.0, 681.0, -96.8], [-86.0, 641.0, 655.0, -83.8]]


func play_door() -> bool:
	if not await slam_on(548.5) or not await storm_reaches(5.1):
		return false
	hold(1)
	await until(past(549.6, 1), 60)
	await leave_the_ground(1)
	if not await sail_to_the_floor(1, -171.0, 585.0, 588.0, [Vector2(550, -175), Vector2(574, -174), Vector2(582, -171.7), Vector2(590, -171.5)]):
		return fail("the first door")
	return await take_the_second_plate() and await take_the_third_and_fourth()


func take_the_second_plate() -> bool:
	if not await stand_at(588.0):
		return false
	await jump()
	if not await slam_on_spring(589.5, -172.0):
		return false
	if not await steer_to(585.0, -191.0, 583.6, 586.4):
		return fail("the sill")
	if not await storm_reaches(2.5, 0.8):
		return false
	await leave_the_ground(-1)
	if not await sail_to_the_floor(-1, -189.0, 542.0, 549.0):
		return fail("the second plate")
	if not await slam_on(546.5) or not await storm_reaches(5.1):
		return false
	hold(1)
	await until(past(548.4, 1), 60)
	await leave_the_ground(1)
	await until(func() -> bool: return player().velocity.y > -20.0, 60)
	await dash(1, -1)
	await wait(9)
	return await sail_to_the_floor(1, -191.0, 591.0, 599.0, [Vector2(550, -193), Vector2(582, -192.7), Vector2(589, -191.6), Vector2(600, -191.5)]) or fail("the second door")


func take_the_third_and_fourth() -> bool:
	if not await slam_on(595.5) or not await storm_reaches(5.1):
		return false
	hold(1)
	await until(past(596.2, 1), 60)
	await leave_the_ground(1)
	await sail(1, past(619.9, 1), [Vector2(599, -191.7), Vector2(620, -191.7)])
	await dash(1, -1)
	await wait(9)
	if not await sail_to_the_floor(1, -190.0, 631.0, 640.0):
		return fail("the fourth plate")
	if not await slam_on(633.5) or not await storm_reaches(2.3, 1.0):
		return false
	await leave_the_ground(-1)
	if not await sail(-1, past(616.0, -1), [Vector2(632, -191.6), Vector2(612, -191.4)]):
		return fail("the hatch")
	release("move_up")
	steer(614.0)
	await until(past(615.4, -1), 20)
	await dash(0, -1)
	await wait(10)
	hold(-1)
	await until(func() -> bool: return player().is_on_wall_only() or cell().y < -202.0, 40)
	return await climb_out(1, -202.0, 616.0, 641.0)


func play_leaf() -> bool:
	if not await stand_at(639.0) or not await storm_reaches(4.6):
		return false
	hold(1)
	await until(past(641.5, 1), 60)
	for leaf: Array in LEAVES:
		if not await fall_through(leaf):
			return fail("shelf %.0f" % leaf[0])
	await sail(1, func() -> bool: return cell().y > -74.0)
	await dash(1, -1)
	await wait(9)
	return await sail_to_the_floor(1, -70.0, 665.0, 695.0)


## glides to the gap, lets go over it, and hangs at the wall below until the storm turns
func fall_through(leaf: Array) -> bool:
	var middle: float = (leaf[1] + leaf[2]) / 2.0
	var in_the_middle: bool = leaf[1] > 645.0 and leaf[2] < 680.0
	for i in 400:
		var toward := signi(roundi(middle - cell().x - player().wind.air_speed * 0.3 / T))
		var inside: bool = cell().x > leaf[1] + 0.6 and cell().x < leaf[2] - 0.6
		if cell().y > leaf[3]:
			return true
		if cell().y > leaf[0] + 0.5:
			var fall := sqrt(2.0 * (leaf[3] - cell().y) * T / 980.0)
			if fposmod(-storm(), 5.2) > fall and not in_the_middle and (not player().is_on_wall_only() or Input.is_action_pressed("move_up")):
				press("move_up")
			else:
				release("move_up")
			steer(middle)
		elif in_the_middle and absf(player().wind.air_speed) > 100.0 and not (inside and cell().y > leaf[0] - 2.8):
			var wind := signf(player().wind.air_speed)
			var edge: float = leaf[2] + 2.0 if wind < 0.0 else leaf[1] - 2.0
			press("move_up")
			hold(roundi(wind if (edge - cell().x) * wind > 7.5 * maxf(leaf[0] - 2.4 - cell().y, 0.0) / 3.75 else -wind))
		elif inside:
			release("move_up")
			hold(toward)
		else:
			press("move_up")
			hold(toward)
		await step()
		if interrupted():
			return false
	return false


## the echo presses what he pressed three seconds ago
func echo_after(tick: int, ticks: int) -> bool:
	hold(0)
	return await until(func() -> bool: return Engine.get_physics_frames() >= tick + ticks, 400)


func play_eye() -> bool:
	if not await run_and_jump_at(702.5, 1):
		return false
	await until(past(709.0, 1), 40)
	await dash(0, -1)
	await wait(9)
	if not await steer_to(706.0, -80.0, 703.0, 708.0):
		return fail("the first light plate")
	var pressed := Engine.get_physics_frames()
	await stand_at(706.0)
	await echo_after(pressed, 50)
	if not await run_and_jump_at(706.7, 1):
		return false
	await until(past(711.0, 1), 40)
	await dash(0, -1)
	await wait(9)
	if not await sail_to_the_floor(1, -70.0, 721.0, 728.0) or not await stand_at(725.5):
		return fail("the first heavy plate")
	await echo_after(pressed, 176)
	if not await slam_on(724.3) or not await run_to(738.0, 1):
		return false
	return await play_the_tunnel_of_the_eye() and await play_the_two_gates()


func play_the_tunnel_of_the_eye() -> bool:
	await dart(1)
	await wait(9)
	hold(1)
	await until(func() -> bool: return player().abilities.is_dash_charged() and grounded(), 60)
	await dart(1)
	if not await run_to(757.8, 1):
		return false
	var pressed := Engine.get_physics_frames()
	hold(-1)
	await until(func() -> bool: return cell().x < 755.0 and player().abilities.is_dash_charged(), 60)
	await dart(-1)
	if not await run_to(737.4, -1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await dash(1, -1)
	await wait(9)
	hold(1)
	if not await until(grounded, 90) or not await run_to(755.0, 1):
		return fail("the way over the tunnel")
	await echo_after(pressed, 178)
	return await slam_on(757.5) and await run_to(767.0, 1)


func blade_falls(x: float) -> bool:
	var blade: RailSaw = nearest("RailSaw", Vector2(x, -80.0))
	var before := blade.blade_position().y
	for i in 120:
		await step()
		var now := blade.blade_position().y
		if now > before and absf(now / T + 79.5) < 0.4:
			return true
		before = now
	return false


func play_the_two_gates() -> bool:
	if not await stand_at(770.8):
		return false
	var pressed := Engine.get_physics_frames()
	await echo_after(pressed, 25)
	if not await blade_falls(795.0):
		return false
	await wait(10)
	if not await run_and_jump_at(774.6, 1):
		return false
	await until(func() -> bool: return player().velocity.y > -40.0, 40)
	await dart(1)
	if not await until_landed(-80, 786.0, 791.0, 90):
		return fail("the pillar")
	if not await stand_at(787.6) or not await until(func() -> bool: return player().abilities.is_dash_charged(), 60) or not await blade_falls(795.0) or not await run_and_jump_at(788.6, 1):
		return false
	await until(func() -> bool: return player().velocity.y > -40.0, 40)
	await dart(1)
	if not await until_landed(-76, 800.0, 807.0, 90):
		return fail("the first gate")
	if not await run_to(808.0, 1) or not await run_and_jump_at(810.0, 1):
		return fail("the first gate is shut")
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await dash(0, -1)
	await wait(9)
	if not await sail(1, past(817.0, 1)):
		return false
	release("move_up")
	return await until(grounded, 60) and await run_to(825.0, 1) or fail("the second gate")
