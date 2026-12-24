extends "res://tests/routes/level09_lines.gd"
## Level 9, the second gallery: inside the ore


func play_first_seam() -> bool:
	await run_to(3.4, 1)
	await dash(Vector2i(1, 0))
	hold(1)
	if not await run_to(12.0, 1, 90):
		return fail("plug")
	if not await stand_at(18.6):
		return fail("stand")
	await jump()
	await wait(3)
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until_landed(-8, 20.4, 30, 90):
		return fail("up")
	if not await stand_at(34.0):
		return fail("stand 2")
	await dash(Vector2i(0, 1))
	if not await until_landed(4, 32, 40, 90):
		return fail("down")
	return await run_to(46, 1, 200)


func play_burst() -> bool:
	if not await run_and_jump_at(-0.5, 1):
		return fail("run")
	await apex(-40)
	if not await through(Vector2i(1, 0), 1):
		return fail("c1")
	if not await until(func() -> bool: return cell().x > 14.9, 30):
		return fail("w1")
	if not await through(Vector2i(1, 0), 1):
		return fail("c2")
	if not await through(Vector2i(0, -1), 0):
		return fail("c3")
	await dash(Vector2i(1, -1))
	hold(1)
	if not await until_landed(-7, 26, 37, 60):
		return fail("island")
	if not await run_and_jump_at(36.5, 1):
		return fail("run 2")
	await apex(-40)
	if not await through(Vector2i(1, 0), 1):
		return fail("c4")
	if not await until(func() -> bool: return cell().x > 51.8, 30):
		return fail("w3")
	if not await through(Vector2i(1, 0), 1):
		return fail("c5")
	if not await until(func() -> bool: return cell().x > 61.8, 30):
		return fail("w4")
	await dash(Vector2i(1, 0))
	hold(1)
	return await until(func() -> bool: return cell().x > 69 and player().is_on_floor(), 60) or fail("end")


func play_den() -> bool:
	var k := slab(36.5, -1.5)
	if not await run_to(2.0, 1):
		return fail("in")
	if not await until(func() -> bool: return k.state == 1, 60):
		return fail("no trigger")
	hold(0)
	if not await stand_at(2.0):
		return fail("stand")
	await until(func() -> bool: return k.state == 2, 60)
	await jump()
	await apex(-60)
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor(), 90):
		return fail("over it")
	if not await run_to(34.0, 1, 300):
		return fail("house %s" % k.travel)
	if not await stand_at(37.0):
		return fail("under the hole")
	await jump()
	await apex(-60)
	await dash(Vector2i(0, -1))
	hold(1)
	return await until_landed(-10, 38.5, 51, 90) or fail("out")


func play_posts() -> bool:
	var k := slab(-7.5, -1.5)
	var face := func() -> float: return k.travel / 16.0 - 1.0
	if not await run_to(2.6, 1):
		return fail("hole")
	await stop()
	if not await until(func() -> bool: return cell().y > 1.8 and player().is_on_floor(), 120):
		return fail("pit 0")
	for i in 4:
		var x := 3.5 + 11.0 * i
		if not await stand_at(x):
			return fail("pit %d" % i)
		var free := func() -> bool: return face.call() < x - 2.2 and (k.state == 4 or k.state == 0)
		if not await until(free, 400):
			return fail("wait %d state %d face %.0f" % [i, k.state, face.call()])
		hold(1)
		await jump()
		if not await until(func() -> bool: return cell().y < 0.4 and cell().x > x + 1.6 and player().is_on_floor(), 60):
			return fail("out %d" % i)
		if not await run_to(x + 3.4, 1, 60):
			return fail("to post %d" % i)
		await dash(Vector2i(1, 0))
		hold(1)
		if not await run_to(x + 9.3, 1, 60):
			return fail("post %d" % i)
		await stop()
		if not await until(func() -> bool: return cell().y > 1.0, 60):
			return fail("next pit %d %s" % [i + 1, where()])
	if not await until(func() -> bool: return cell().y > 6.8 and player().is_on_floor(), 60):
		return fail("out below")
	return await run_to(56, 1, 90)


func play_hub() -> bool:
	if not await stand_at(19.0):
		return fail("floor")
	await dash(Vector2i(0, 1))
	if not await until(func() -> bool: return cell().y > 7.8 and player().is_on_floor(), 90):
		return fail("down")
	if not await run_and_jump_at(14.6, -1):
		return fail("wall")
	await apex(-60)
	await dash(Vector2i(-1, 0))
	hold(-1)
	if not await until(func() -> bool: return cell().y > 7.8 and player().is_on_floor(), 90):
		return fail("behind the wall")
	if not await run_to(-5.9, -1, 200):
		return fail("plate h2")
	if not await charged(30):
		return fail("no dash")
	if not await run_and_jump_at(-4.6, 1):
		return fail("over the runner")
	await apex(-60)
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until(func() -> bool: return cell().x > 9.0, 60):
		return fail("back through")
	if not await run_to(18.4, 1, 200):
		return fail("under the hole")
	await jump()
	await apex(-60)
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until_landed(0, 20.4, 25, 120):
		return fail("up again")
	if not await run_and_jump_at(21.6, -1):
		return fail("over the hole")
	if not await until_landed(0, 9, 18, 60):
		return fail("over the hole 2")
	if not await _up(8.8, 1, -8):
		return false
	for x: float in [18.4, 26.4, 34.4]:
		if not await run_to(x, 1, 200):
			return fail("wall %.0f" % x)
		await dash(Vector2i(1, 0))
		hold(1)
	if not await run_to(43.5, 1, 200):
		return fail("plate h3")
	if not await run_to(17, -1, 400):
		return fail("back")
	if not await _up(10.5, 1, -16):
		return false
	if not await _up(13.5, -1, -24):
		return false
	if not await run_to(9.5, -1, 100):
		return fail("plate h1")
	if not await run_and_jump_at(11.5, 1):
		return fail("below the exit")
	await apex(-40)
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until_landed(-30, 14.5, 25, 120):
		return fail("exit rim")
	return await run_to(22, 1, 200) or fail("gate")


func _up(x: float, side: int, rim: float) -> bool:
	if not await stand_at(x):
		return fail("stand under %.0f" % rim)
	if not await charged(30):
		return fail("no charge under %.0f" % rim)
	await jump()
	await apex(-40)
	await dash(Vector2i(0, -1))
	hold(side)
	return await until_landed(rim, 7, 16, 120) or fail("rim %.0f" % rim)
