extends "res://tests/routes/level20_sky_moves.gd"
## the lift, the siphons, the breath, the beat hall, the hooks and the falling ceiling

const LOFT_ROW := -86.0
const BEAT_CUE := 26
const HOOKS: Array[Vector2] = [Vector2(61.5, -43.9), Vector2(67.5, -51.9), Vector2(64.5, -64.9)]
const HOOK_EARLY := 2.6


func play_sun_lift() -> bool:
	if not await run_to(68.4, 1):
		return false
	hold(0)
	await until(func() -> bool: return player().velocity.y < -300.0, 30)
	await until(func() -> bool: return player().velocity.y > -250.0, 90)
	if not await glide_to(64.5, func() -> bool: return cell().y < 0.3):
		return false
	return await glide_to(60.0, func() -> bool: return cell().x < 61.8 and grounded(), 120)


func play_first_dive() -> bool:
	hold(-1)
	await until(func() -> bool: return cell().x < 58.4, 60)
	hold(0)
	await until(func() -> bool: return cell().y > 11.0, 90)
	if not await glide_to(49.0, grounded, 200):
		return false
	return landed_on(19.0, 47.5, 51.5) or fail("missed the first window %s" % where())


func play_lamp_shaft() -> bool:
	if not await stand_at(47.3):
		return false
	var moths := swarm_near(Vector2(44, 1))
	var lamp := lantern_at(Vector2(44, 10))
	# lit while they hang at home they come down from straight above
	if not await light(lamp):
		return false
	await until(func() -> bool: return moths.global_position.distance_to(lamp.light_position()) < 14.0, 200)
	await jump()
	await until(func() -> bool: return player().velocity.y > -40.0, 60)
	await dash_up()
	if not await step_on(moths, func() -> float: return 44.9 if cell().y < 8.0 else 47.4):
		return false
	await until(func() -> bool: return player().velocity.y > -20.0, 60)
	await dash_up()
	hold(-1)
	await until(func() -> bool: return player().velocity.y >= 0.0, 60)
	return await glide_to(38.5, grounded, 90) and landed_on(-2.0, 37.0, 40.5) or fail("missed the second lip %s" % where())


func play_cracked_dive() -> bool:
	hold(-1)
	await until(func() -> bool: return cell().x < 36.5, 60)
	hold(0)
	for row: float in [1.0, 5.0, 9.0]:
		await slam()
		if not await until(func() -> bool: return cell().y > row + 0.4, 60):
			return fail("the floor at %s held %s" % [row, where()])
	await until(func() -> bool: return cell().y > 12.6, 60)
	await dash_side(-1)
	hold(-1)
	await until(grounded, 60)
	return landed_on(16.0, 20.0, 31.0) or fail("missed the second window %s" % where())


func play_spring_shaft() -> bool:
	if not await stand_at(25.4):
		return false
	hold(-1)
	await jump()
	await until(func() -> bool: return cell().x < 23.9, 30)
	hold(0)
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await slam()
	await until(func() -> bool: return player().velocity.y < -400.0, 60)
	hold(-1)
	await until(func() -> bool: return player().velocity.y > -120.0, 90)
	await dash_up()
	hold(-1)
	await until(func() -> bool: return cell().y < -13.2, 60)
	return await until(grounded, 60) and landed_on(-13.0, 16.0, 20.6) or fail("missed the third lip %s" % where())


func play_ledge_dive() -> bool:
	hold(-1)
	await until(func() -> bool: return cell().x < 13.2, 60)
	if not await glide_to(11.0, func() -> bool: return cell().y > -0.6, 240):
		return false
	if not await glide_to(15.2, func() -> bool: return cell().y > 6.2, 240):
		return false
	if not await glide_to(6.5, grounded, 100):
		return false
	return landed_on(9.0, 2.0, 9.0) or fail("missed the third window %s" % where())


func play_breath() -> bool:
	var vent := vent_at(Vector2(4, 8))
	if not await stand_at(6.0):
		return false
	await until(func() -> bool: return vent.stage() != Vent.Stage.WARN, 200)
	if not await until(func() -> bool: return vent.stage() == Vent.Stage.WARN, 300):
		return fail("the grate never hissed")
	hold(-1)
	await jump()
	await until(func() -> bool: return cell().x < 4.8, 20)
	release("move_up")
	await slam()
	hold(0)
	if not await until(func() -> bool: return player().velocity.y < -600.0, 40):
		return fail("the grate never threw me %s" % where())
	for i in 2:
		await fall_at(4.1, func() -> bool: return player().velocity.y > -100.0, 90)
		await dash_up()
		await until(func() -> bool: return state() != &"Dash" and player().velocity.y > -400.0, 30)
	hold(1)
	return await glide_to(7.6, grounded, 120) and landed_on(-34.0, 5.6, 9.4) or fail("missed the hall ledge %s" % where())


## the whole hall at full speed, one jump a beat
func play_beat_hall() -> bool:
	if not await stand_at(6.6):
		return false
	var bell := phases()
	if not await until(func() -> bool: return bell.group != 0 and bell.ticks_to_swap() == BEAT_CUE, 400):
		return fail("the bell never rang")
	for edge: float in [8.9, 24.9, 40.9, 56.9]:
		hold(1)
		await until(func() -> bool: return cell().x > edge - 0.35, 90)
		await jump()
		await until(func() -> bool: return not grounded(), 8)
		if not await until(grounded, 80):
			return fail("no block after %s %s" % [edge, where()])
	hold(0)
	return landed_on(-34.0, 62.6, 69.0) or fail("missed the bank %s" % where())


## from hook to hook without coming to rest
func play_three_hooks() -> bool:
	if not await stand_at(65.0):
		return false
	for hook in HOOKS:
		var goal := world_of(hook)
		await until(func() -> bool: return screen_rect().has_point(goal), 20)
		if not await shoot(goal):
			return false
		await wait(3)
		if not await hooked_within(40):
			return fail("hook %s was not caught" % hook)
		await until(func() -> bool: return cell().y < hook.y + HOOK_EARLY, 90)
	await let_go()
	hold(-1)
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	return await glide_to(60.8, grounded, 90) and landed_on(-62.0, 57.4, 62.9) or fail("missed the hammer hall %s" % where())


func play_falling_ceiling() -> bool:
	hold(-1)
	for edge: float in [52.0, 40.0, 28.0]:
		await until(func() -> bool: return cell().x < edge + 0.35, 120)
		await jump()
		await wait(6)
		release("move_up")
		await until(grounded, 60)
		hold(-1)
	return await until(func() -> bool: return cell().x < 10.4, 200) or fail("never got under the ceiling %s" % where())


func play_last_chimney() -> bool:
	if not await stand_at(8.4) or not await climb_between(LOFT_ROW + 5.4, 8.0, 10.0):
		return false
	await until(func() -> bool: return player().velocity.y > -60.0, 60)
	await dash_up()
	hold(-1)
	return await glide_to(5.0, grounded, 90) and landed_on(LOFT_ROW, 1.4, 7.4) or fail("missed the loft %s" % where())
