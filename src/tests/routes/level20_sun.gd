extends "res://tests/routes/level20_moths.gd"
## the wheel of the sun, its four seals and the portal

const BOARD_DEG := 40.0
const LEAVE_DEG := 163.0

var _platform := 0


func sun_wheel() -> Cog:
	return nearest("Cog", Vector2(35, WHEEL_ROW)) as Cog


func platform_cell(cog: Cog, index: int) -> Vector2:
	return cells_of(cog.to_global(cog.platform_position(index)))


func platform_deg(cog: Cog, index: int) -> float:
	return fposmod(rad_to_deg(cog.angle()) + 360.0 * index / cog.platforms, 360.0)


## the platform whose angle is between lo and hi, or the first to come there
func coming(cog: Cog, lo: float, hi: float, max_frames := 400) -> int:
	for frame in max_frames:
		for i in cog.platforms:
			var at := platform_deg(cog, i)
			if at >= lo and at <= hi:
				return i
		await step()
		if interrupted():
			return -1
	return -1


func ride_round(cog: Cog, index: int, until_deg: float, max_frames := 600) -> bool:
	for frame in max_frames:
		var left := fposmod((until_deg - platform_deg(cog, index)) * signf(cog.deg_per_s), 360.0)
		if left < 2.0 or left > 300.0:
			hold(0)
			return true
		stay_over(platform_cell(cog, index).x)
		await step()
		if interrupted():
			return false
	return fail("never came round %s" % where())


func stay_over(x: float) -> void:
	var off := x - cell().x
	hold(0 if absf(off) < 0.5 else signi(roundi(off * 2.0)))


func catch_platform(cog: Cog, index: int, max_frames := 240) -> bool:
	for frame in max_frames:
		if grounded():
			release("move_up")
			hold(0)
			return cell().distance_to(platform_cell(cog, index)) < 4.0 or fail("landed beside the platform %s" % where())
		if player().velocity.y >= 0.0 and cell().y < platform_cell(cog, index).y + 1.0:
			press("move_up")
		glide_toward(platform_cell(cog, index).x)
		await step()
		if interrupted():
			return false
	return fail("never caught the platform %s" % where())


func shoot_seal(cell_at: Vector2) -> bool:
	var target := nearest("SwitchTarget", cell_at) as SwitchTarget
	await until(func() -> bool: return screen_rect().grow(-4.0).has_point(target.global_position), 40)
	if not await shoot(target.global_position):
		return false
	await until(target.is_on, 40)
	await let_go()
	return target.is_on() or fail("seal %s stayed dark %s" % [cell_at, where()])


func play_seal_pit() -> bool:
	if not await stand_at(58.2):
		return false
	hold(-1)
	await jump()
	await until(func() -> bool: return cell().x < 56.4, 40)
	hold(0)
	await slam()
	await until(func() -> bool: return cell().y > WHEEL_ROW + 10.6, 60)
	await slam()
	if not await until(func() -> bool: return cell().y > WHEEL_ROW + 18.0 and grounded(), 60):
		return fail("never reached the plate %s" % where())
	await wait(3)
	if not await recall_now():
		return false
	return await glide_to(51.9, grounded, 90) and landed_on(WHEEL_ROW + 10, 47.6, 53.4) or fail("the recall did not bring him up %s" % where())


func play_boarding() -> bool:
	if not await stand_at(48.6):
		return false
	_platform = await coming(sun_wheel(), BOARD_DEG, BOARD_DEG + 6.0)
	hold(-1)
	await jump()
	await until(func() -> bool: return not grounded(), 10)
	return await catch_platform(sun_wheel(), _platform)


func play_slot_seal() -> bool:
	for frame in 400:
		stay_over(platform_cell(sun_wheel(), _platform).x)
		if cell().y < WHEEL_ROW - 1.4:
			break
		await step()
	hold(0)
	return await shoot_seal(Vector2(69, WHEEL_ROW - 3))


func play_pier_seal() -> bool:
	if not await ride_round(sun_wheel(), _platform, LEAVE_DEG):
		return false
	hold(-1)
	await jump()
	await until(func() -> bool: return not grounded(), 10)
	release("move_up")
	if not await fall_at(19.4, grounded, 90) or not landed_on(WHEEL_ROW + 9, 17.6, 21.4):
		return fail("missed the pier %s" % where())
	await wait(4)
	var plate := nearest("SwitchPlate", Vector2(19, WHEEL_ROW + 8)) as SwitchPlate
	return plate.is_on() or fail("the pier seal stayed dark %s" % where())


func play_pier_moths() -> bool:
	var moths := swarm_near(Vector2(13, WHEEL_ROW))
	var lamp := lantern_at(Vector2(12, WHEEL_ROW + 8))
	if not await stand_at(18.6) or not await light(lamp):
		return false
	await until(func() -> bool: return moths.global_position.distance_to(lamp.light_position()) < 20.0, 90)
	hold(-1)
	await jump()
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	if not await step_on(moths, func() -> float: return 12.6):
		return false
	release("move_up")
	await fall_at(11.7, func() -> bool: return player().velocity.y > -60.0, 60)
	await dash_up()
	await fall_at(10.6, func() -> bool: return player().velocity.y >= -60.0, 40)
	return await glide_to(6.0, grounded, 120) and landed_on(WHEEL_ROW - 4, 1.4, 7.4) or fail("missed the spring ledge %s" % where())


func play_last_seal() -> bool:
	if not await spring_slam(4.5, 6.4):
		return false
	await until(func() -> bool: return cell().y < WHEEL_ROW - 7.0, 60)
	return await shoot_seal(Vector2(4, WHEEL_ROW - 20))


func play_into_the_sun() -> bool:
	hold(1)
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await fall_at(6.0, func() -> bool: return cell().y > WHEEL_ROW - 14.0, 90)
	await dash_side(1)
	if not await glide_to(35.5, func() -> bool: return cell().x > 32.8, 200):
		return false
	release("move_up")
	for row: float in [-4.0, -1.0]:
		await slam()
		if not await fall_at(35.5, func() -> bool: return cell().y > WHEEL_ROW + row + 0.4 or level.is_completed(), 60):
			return fail("the floor at %s held %s" % [row, where()])
	await fall_at(35.5, level.is_completed, 60)
	return level.is_completed() or fail("missed the portal %s" % where())
