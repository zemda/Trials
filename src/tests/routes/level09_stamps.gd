extends "res://tests/routes/level09_vein.gd"
## Level 9, the second gallery: the stamps and the collapse



func play_train() -> bool:
	var k := slab(61, 2.5)
	if not await stand_at(5.5):
		return fail("step")
	if not await until(func() -> bool: return k.state == 1, 60):
		return fail("no trigger")
	if not await run_and_jump_at(1.5, -1):
		return fail("step back")
	if not await until_landed(0, -11, 0.4, 60):
		return fail("home")
	if not await stand_at(-3.5):
		return fail("stand")
	if not await slab_in(k, 3, 200):
		return fail("train does not come")
	await run_and_jump_at(-0.4, 1)
	if not await until_landed(1.5, 7, 22, 60):
		return fail("on it")
	await stand_at(19.0, 60)
	if not await until(func() -> bool: return cell().x > 25.6, 600):
		return fail("beam 1 %.0f" % k.travel)
	await jump()
	hold(1)
	if not await until_landed(1.5, 28, 36, 60):
		return fail("on it 2")
	hold(0)
	if not await until(func() -> bool: return cell().x > 32.5, 600):
		return fail("wall")
	if not await up_over(1, -7):
		return fail("roof")
	if not await stand_at(43.0):
		return fail("roof end")
	if not await until(func() -> bool: return 54 - k.travel / 16.0 + 15.0 > 50, 600):
		return fail("train late")
	await run_to(44.6, 1)
	if not await drift(46.5, func() -> bool: return player().is_on_floor(), 90):
		return fail("on it 3")
	if not await run_and_jump_at(52.6, 1):
		return fail("end run")
	return await until_landed(0, 53.5, 69, 60) or fail("door")


func _jaw(k: Crusher, b: float, left: bool) -> bool:
	var home := 8.3 if left else 0.7
	if not await stand_at(home):
		return fail("base")
	if not await until(func() -> bool: return k.state == 4 and k.travel < 122.0 and k.travel > 100.0, 900):
		return fail("no gap")
	hold(0)
	await jump()
	var side := -1 if left else 1
	if not await kick_up(func() -> bool: return cell().y <= b - 9.4, side, 200):
		return fail("climb jaw")
	await dash(Vector2i(0, -1))
	hold(side)
	if not await until(func() -> bool: return player().is_on_floor(), 90):
		return fail("no back")
	if absf(cell().y - (b - 15.5)) > 0.4:
		return fail("not on the back")
	await run_to(3.3 if left else 5.7)
	await jump()
	hold(side)
	return await until_landed(b - 17, -3 if left else 7, 2 if left else 12, 60) or fail("lip")


func play_jaws() -> bool:
	for i in 4:
		var left := i % 2 == 0
		var b := -17.0 * i
		if not await _jaw(slab(-2.5 if left else 11.5, b - 9.5), b, left):
			return false
	await run_to(12, 1)
	return true


func play_follow() -> bool:
	if not await run_to(-6.2, 1):
		return fail("hole")
	hold(1)
	if not await until(func() -> bool: return cell().y > -0.2 and player().is_on_floor(), 90):
		return fail("drop")
	for x: float in [1.2, 10.2, 19.2]:
		if not await run_to(x, 1, 200):
			return fail("to plug %.0f" % x)
		await dash(Vector2i(1, 0))
		hold(1)
	if not await run_and_jump_at(25.4, 1):
		return fail("step 1")
	hold(1)
	if not await until_landed(-2, 26, 29, 60):
		return fail("step 1 land")
	await dash(Vector2i(1, 0))
	hold(1)
	if not await run_and_jump_at(32.2, 1):
		return fail("step 2")
	hold(1)
	if not await until_landed(-4, 33, 36, 60):
		return fail("step 2 land")
	await dash(Vector2i(1, 0))
	hold(1)
	if not await run_and_jump_at(43.5, 1):
		return fail("pit")
	if not await until(func() -> bool: return cell().x > 52.4, 60):
		return fail("over the pit")
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until_landed(-4, 57.5, 70, 60):
		return fail("through")
	for spot: Vector3 in [Vector3(66.0, 1, 3), Vector3(73.6, 1, 10), Vector3(61.8, -1, 21)]:
		if not await run_to(spot.x, int(spot.y), 120):
			return fail("ore floor %s" % spot)
		await dash(Vector2i(0, 1))
		if not await until_landed(int(spot.z), 55.5, 83, 60):
			return fail("hole %s" % spot)
	if not await run_and_jump_at(70.8, 1):
		return fail("out of the trough")
	if not await until_landed(17, 74.6, 83, 60):
		return fail("sill")
	return true


## seconds since the last stroke
func _clock(k: Crusher) -> float:
	var total := k.period_ticks()
	return ((k._tick + int(round(k.phase * total))) % total) / 60.0


## what the carriage has to lose to bring him under the ram while it is up
func _lack(k: Crusher, x0: float, from: float) -> float:
	var at := fposmod(_clock(k) + (x0 - 0.5 - from) / 4.69, 3.0)
	return 0.0 if at > 1.15 and at < 2.05 else fposmod(1.3 - at, 3.0)


## hooks the carriage and makes sure that it runs: once in a while it goes on rolling home with him on it
func _pull(rail: RailHook) -> bool:
	for i in 4:
		if not await catch(rail):
			return false
		await wait(14)
		var before := car(rail).x
		await wait(3)
		if car(rail).x > before:
			return true
		await let_go()
		await wait(4)
	return fail("the carriage does not run")


func play_brake() -> bool:
	var rail := nearest("RailHook", Vector2(4.5, -9.5)) as Node2D
	if not await stand_at(-1.5):
		return fail("stand")
	var first := slab(16.5, -14.5)
	if not await until(func() -> bool: return absf(fposmod(_clock(first) + 2.5, 3.0) - 1.5) < 0.05, 200):
		return fail("clock")
	if not await catch(rail):
		return false
	for x: float in [15.0, 43.0]:
		var k := slab(x + 1.5, -14.5)
		if not await until(func() -> bool: return car(rail).x > x - 8.5 and cell().y < -5.0, 400):
			return fail("ride to %.0f" % x)
		for i in 8:
			var lack := _lack(k, x, car(rail).x)
			if lack == 0.0:
				break
			var off := minf(lack / 1.93, 0.45)
			await let_go()
			if off > 0.3:
				await dash(Vector2i(0, -1))
			hold(0)
			await wait(maxi(1, roundi(off * 60.0) - (16 if off > 0.3 else 8)))
			if not await _pull(rail):
				return false
			if not await until(func() -> bool: return cell().y < -4.5, 120):
				return fail("low")
		if not await until(func() -> bool: return cell().x > x + 3.5, 300):
			return fail("under %.0f" % x)
	if not await ride(rail, func() -> bool: return car(rail).x > 51.2):
		return false
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(-4, 55.5, 71, 90) or fail("end")


func play_props() -> bool:
	var a := slab(-9.5, 3.5)
	await run_to(-1.0, 1)
	hold(1)
	if not await until(func() -> bool: return cell().y > 4.5 and player().is_on_floor(), 60):
		return fail("shelf")
	if not await stand_at(5.0):
		return fail("shelf 2")
	if not await slab_in(a, 3, 300):
		return fail("a does not hammer")
	await dash(Vector2i(-1, 0))
	await wait(12)
	await stop()
	if not await run_to(3.0, 1, 60):
		return fail("out of the mouth")
	await jump()
	await apex(-60)
	await dash(Vector2i(-1, -1))
	hold(-1)
	if not await until_landed(0, -9, 0.4, 60):
		return fail("ledge")
	if not await stand_at(-1.8):
		return fail("wait")
	if not await slab_in(a, 3, 300):
		return fail("a 2")
	if not await run_and_jump_at(18.3, 1):
		return fail("run, slab %d %.0f" % [a.state, a.travel])
	await apex(-60)
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(0, 32.5, 45, 60) or fail("far")


func play_run() -> bool:
	if not await run_and_jump_at(23.4, 1):
		return fail("gap 1")
	if not await run_and_jump_at(38.6, 1):
		return fail("step")
	if not await run_and_jump_at(53.4, 1):
		return fail("gap 2")
	if not await run_and_jump_at(77.4, 1):
		return fail("gap 3")
	await apex(-60)
	await dash(Vector2i(1, 0))
	hold(1)
	return await until(func() -> bool: return cell().x > 112 and player().is_on_floor(), 300) or fail("end")
