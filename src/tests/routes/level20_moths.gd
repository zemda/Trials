extends "res://tests/routes/level20_tower.gd"
## both crossings on the swarms and the herd

const UPPER_ROW := LOFT_ROW - 25.0
const HERD_ROW := UPPER_ROW - 18.0
const WHEEL_ROW := HERD_ROW - 30.0
## ticks after lighting a herd lamp until the next one is lit
const HERD_HANDOVER := 132
## ticks the swarm circles the first lamp before the double flight starts
const SETTLE := 30


## lights the lamp, falls, passes under the hanging wall, steps on the swarm and over the standing one
func cross_trough(stand: float, row: float, lamp_at: Vector2, home: Vector2, top: float, land: Vector2) -> bool:
	var moths := swarm_near(home)
	var lamp := lantern_at(lamp_at)
	if not await stand_at(stand) or not await light(lamp):
		return false
	await until(func() -> bool: return moths.global_position.distance_to(lamp.light_position()) < 110.0, 200)
	hold(1)
	await until(func() -> bool: return cell().y > row + 1.0, 90)
	if not await step_on(moths, func() -> float: return lamp_at.x + 0.5):
		return false
	hold(1)
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	await dash_up()
	hold(1)
	await until(func() -> bool: return player().velocity.y >= 0.0, 60)
	return await glide_to(land.y, grounded, 90) and landed_on(top, land.x - 1.0, land.y + 1.0) or fail("missed the pillar at %s %s" % [land, where()])


func play_first_trough() -> bool:
	return await cross_trough(6.4, LOFT_ROW, Vector2(25, LOFT_ROW + 8), Vector2(33, LOFT_ROW - 8), LOFT_ROW - 2, Vector2(32.5, 34.5))


func play_second_trough() -> bool:
	return await cross_trough(34.4, LOFT_ROW - 2, Vector2(53, LOFT_ROW + 6), Vector2(62, LOFT_ROW - 10), LOFT_ROW - 5, Vector2(60.5, 64.0))


func play_loft_spring() -> bool:
	if not await spring_slam(66.5, 64.3):
		return false
	hold(-1)
	await until(func() -> bool: return cell().y < UPPER_ROW - 0.2, 90)
	return await glide_to(61.0, grounded, 120) and landed_on(UPPER_ROW, 58.6, 63.4) or fail("missed the upper ledge %s" % where())


## both swarms in one flight, the second lamp lit in mid-air
func play_two_in_one_flight() -> bool:
	var first := swarm_near(Vector2(32, UPPER_ROW - 8))
	var near_lamp := lantern_at(Vector2(40, UPPER_ROW + 8))
	var second := swarm_near(Vector2(11, UPPER_ROW - 7))
	var far_lamp := lantern_at(Vector2(12, UPPER_ROW + 5))
	if not await stand_at(59.6) or not await light(near_lamp):
		return false
	await until(func() -> bool: return first.global_position.distance_to(near_lamp.light_position()) < 110.0, 200)
	await wait(SETTLE)
	hold(-1)
	await until(func() -> bool: return cell().y > UPPER_ROW + 1.0, 90)
	if not await step_on(first, func() -> float: return 40.5):
		return false
	hold(-1)
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	await dash_up()
	if not await glide_to(26.0, func() -> bool: return cell().x < 28.5, 90):
		return false
	press("move_up")
	await shoot(far_lamp.light_position())
	for i in 40:
		press("move_up")
		glide_toward(14.0)
		await step()
		if far_lamp.is_lit():
			break
	await let_go()
	if not far_lamp.is_lit():
		return fail("the second lantern stayed dark %s" % where())
	if not await step_on(second, func() -> float: return 12.6):
		return false
	hold(-1)
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	await dash_up()
	return await glide_to(4.0, grounded, 120) and landed_on(UPPER_ROW - 5, 1.0, 6.4) or fail("missed the left bank %s" % where())


func play_bank_chimney() -> bool:
	if not await stand_at(3.4) or not await climb_between(HERD_ROW - 0.1, 3.0, 5.0):
		return false
	return await glide_to(7.6, grounded, 60) and landed_on(HERD_ROW, 5.6, 9.4) or fail("missed the herd hall %s" % where())


func herd_lamp(index: int) -> Lantern:
	return lantern_at(Vector2(18 + 12 * index, HERD_ROW - 6) if index < 4 else Vector2(63, HERD_ROW - 9))


## hands the moths from light to light, the next one lit while the last one flickers
func play_herd() -> bool:
	if not await stand_at(7.4) or not await until(func() -> bool: return screen_rect().has_point(herd_lamp(0).light_position()), 60) \
			or not await light(herd_lamp(0)):
		return false
	var lit_at := Engine.get_physics_frames()
	for i in 4:
		if not await stand_at(18.8 + 12.0 * i + (1.8 if i == 3 else 0.0)):
			return false
		await until(func() -> bool: return Engine.get_physics_frames() >= lit_at + HERD_HANDOVER or not herd_lamp(i).is_lit(), 300)
		if not await light(herd_lamp(i + 1)):
			return false
		lit_at = Engine.get_physics_frames()
		if i < 3 and not await over_hurdle(23.0 + 12.0 * i):
			return fail("stuck at hurdle %d %s" % [i, where()])
	return true


func over_hurdle(x: float) -> bool:
	hold(1)
	await until(func() -> bool: return cell().x > x - 2.2, 60)
	await jump()
	await wait(6)
	release("move_up")
	return await until(func() -> bool: return grounded() and cell().x > x + 3.0, 80)


func play_end_shaft() -> bool:
	var moths := swarm_near(Vector2(54, HERD_ROW - 6))
	if not await stand_at(66.8):
		return false
	await until(func() -> bool: return moths.global_position.distance_to(herd_lamp(4).light_position()) < 16.0, 300)
	await jump()
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	await dash_up()
	if not await step_on(moths, func() -> float: return 63.9 if cell().y < HERD_ROW - 11.0 else 66.8):
		return false
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await dash_up()
	return await glide_to(59.0, grounded, 120) and landed_on(WHEEL_ROW + 10, 57.0, 61.4) or fail("missed the ledge of the wheel %s" % where())
