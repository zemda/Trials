extends "res://tests/routes/level09_stamps.gd"
## Level 9, the doors of the galleries and the climb past the old exit


func play_gallery_door(top: float) -> bool:
	if not await stand_at(395.5):
		return fail("slot: stand")
	await jump()
	await apex()
	await dash(Vector2i(0, -1))
	if not await until(is_dash_ready, 40):
		return fail("slot: crystal 1")
	await dash(Vector2i(-1, 0))
	if not await until(is_dash_ready, 40):
		return fail("slot: crystal 2")
	await dash(Vector2i(0, -1))
	hold(-1)
	if not await kick_up(func() -> bool: return cell().y < top - 1.0, -1):
		return false
	hold(-1)
	return await until_landed(top, 376.0, 387.9) or fail("slot: gallery")


func play_back_up(floor_row: float, top: float) -> bool:
	if not await stand_at(389.5):
		return fail("under the slot")
	if not await charged(30):
		return fail("no charge")
	await jump()
	await apex(-40)
	await dash(Vector2i(0, -1))
	return await kick_up(func() -> bool: return player().is_on_floor() and cell().y < top + 0.3, -1)


func play_across() -> bool:
	if not await run_and_jump_at(394.0, -1):
		return fail("ledge")
	await apex(-60)
	await dash(Vector2i(-1, 0))
	hold(-1)
	return await until_landed(-387, 368, 380.3, 90) or fail("opening")


func play_heart() -> bool:
	var rail := nearest("RailHook", Vector2(6.5, -25.5)) as Node2D
	if not await stand_at(-1.5):
		return fail("stand")
	if not await catch(rail):
		return false
	if not await ride(rail, func() -> bool: return car(rail).x > 31.0):
		return false
	hold(0)
	if not await until(below(9.9), 90):
		return fail("drop")
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until(func() -> bool: return cell().x > 25.2, 40):
		return fail("under")
	if not await catch(rail):
		return false
	if not await until(func() -> bool: return car(rail).x > 44.0, 900):
		return fail("up")
	await let_go()
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(-21, 46.4, 57, 90) or fail("through")


func play_ladder() -> bool:
	if not await stand_at(2.0):
		return fail("stand")
	await jump()
	if not await kick_up(func() -> bool: return cell().y < -10.4 and vel().y > -150, 1):
		return false
	await dash(Vector2i(1, 0))
	hold(1)
	await wait(9)
	if not await kick_up(func() -> bool: return cell().y < -27.6 and vel().y > -150, 1):
		return false
	if not is_dash_ready():
		return fail("no charge")
	await dash(Vector2i(-1, 0))
	hold(-1)
	await wait(9)
	if not await kick_up(func() -> bool: return cell().y < -48.4, -1):
		return false
	if is_dash_ready():
		await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(-46, 8.5, 21, 120) or fail("exit")


func _dig(dir: Vector2i, wait_on_floor := true) -> bool:
	if not await charged(90):
		return fail("no charge at %s" % where())
	await dash(dir)
	hold(0)
	if wait_on_floor and not await until(func() -> bool: return player().is_on_floor() and absf(vel().x) < 40.0, 90):
		return fail("no floor at %s" % where())
	return true


func play_ore_field() -> bool:
	if not await run_to(2.6, 1):
		return fail("to the vein")
	await stop()
	for i in 3:
		if not await _dig(Vector2i(1, -1)):
			return false
	for i in 3:
		if not await _dig(Vector2i(1, 0)):
			return false
	if not await charged(60):
		return fail("no charge")
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until_landed(-10, 31.9, 41, 120):
		return fail("ledge")
	return await run_to(35.0, 1, 120) or fail("out")


func play_home() -> bool:
	var k := slab(54.5, 2.5)
	if not await run_to(-5.5, 1):
		return fail("edge")
	hold(0)
	await until(func() -> bool: return player().is_on_floor() and cell().y > 2.0, 60)
	if not await stand_at(-0.5):
		return fail("notch")
	if not await slab_in(k, 3, 200):
		return fail("it does not come")
	await jump()
	hold(1)
	if not await until_landed(1.5, 1, 14, 60):
		return fail("on it")
	if not await run_and_jump_at(15.4, 1):
		return fail("along it")
	await apex(-40)
	for i in 3:
		if not await through(Vector2i(1, 0), 1):
			return fail("c%d" % (i + 1))
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until(func() -> bool: return cell().x > 47.0 and player().is_on_floor(), 60):
		return fail("mouth")
	if not await run_to(60.6, 1, 200):
		return fail("house")
	await dash(Vector2i(1, 0))
	hold(1)
	return await until(func() -> bool: return cell().x > 66, 90) or fail("plug")


func play_inner() -> bool:
	if not await stand_at(10.5):
		return fail("stand")
	await jump()
	await apex(-40)
	for i in 7:
		if not await through(Vector2i(0, -1), 0):
			return fail("c%d" % i)
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until_landed(-46, 14.5, 30, 90):
		return fail("top")
	return await run_to(26, 1, 90) or fail("exit")
