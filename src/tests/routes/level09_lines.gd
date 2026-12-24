extends "res://tests/routes/level09_workings.gd"
## Level 9, the first gallery: the two lines and the upper workings



func _line_d(ways: Array, side: int, what: String) -> bool:
	for d: Vector2i in ways:
		if not await through(d, side):
			return fail("%s, %s at %s" % [what, d, where()])
	return true


func play_fork(low_first: bool) -> bool:
	if not await stand_at(-4.0):
		return fail("stand")
	if not await run_and_jump_at(-0.5, 1):
		return fail("run")
	await apex(-40)
	if low_first:
		if not await _line_d([Vector2i(1, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0)], 1, "low out"):
			return false
		await dash(Vector2i(1, -1))
	else:
		if not await _line_d([Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0)], 1, "high out"):
			return false
	hold(1)
	if not await until_landed(1, 43.5, 61, 90):
		return fail("island")
	if not await run_to(54.6, 1):
		return fail("plate")
	if low_first:
		if not await run_and_jump_at(50.5, -1):
			return fail("run 2")
		await apex(-40)
		if not await _line_d([Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, -1)], -1, "high home"):
			return false
		await dash(Vector2i(-1, -1))
		hold(-1)
		if not await until_landed(-9, -8, -1.0, 90):
			return fail("upper ledge")
	else:
		if not await stand_at(50.0):
			return fail("stand 2")
		hold(-1)
		if not await until(below(3.1), 120):
			return fail("edge")
		if not await _line_d([Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, -1)], -1, "low home"):
			return false
		await dash(Vector2i(-1, -1))
		hold(-1)
		if not await until_landed(0, -8, 0.5, 90):
			return fail("lower ledge")
		if not await stand_at(-1.2):
			return fail("stand 3")
		await jump()
		await apex(-60)
		await dash(Vector2i(0, -1))
		hold(-1)
		if not await until_landed(-9, -8, -1.0, 90):
			return fail("upper ledge")
	return await run_to(-11, -1, 100) or fail("gate")


func play_pick() -> bool:
	var k := slab(6.5, -22.5)
	var shelf := nearest("PhaseBlock", Vector2(5, 0.5))
	var rights := 0
	for go in [2, 3, 1]:
		if not await stand_at(1.0):
			return fail("stand")
		if not await slab_in(k, 0, 400):
			return fail("stone not home")
		while shelf.is_solid(): await wait(1)
		while not shelf.is_solid(): await wait(1)
		await wait(go * 4)
		await run_and_jump_at(3.0, 1)
		if not await until_landed(0, 8.6, 13.6, 60):
			return fail("across")
		if not await stand_at(12.5):
			return fail("aside")
		if not await slab_in(k, 3, 120):
			return fail("stone did not fall")
		if k.travel < 320.0:
			rights += 1
			if rights == 1:
				break
		if not await slab_in(k, 0, 400):
			return fail("stone not home 2")
		if not await run_and_jump_at(9.6, -1):
			return fail("back")
		if not await until_landed(0, -8, 3.6, 60):
			return fail("back over")
		if not await slab_in(k, 3, 120):
			return fail("stone did not fall 2")
	if not await stand_at(11.0):
		return fail("beside")
	await jump()
	await apex(-40)
	await dash(Vector2i(-1, -1))
	hold(-1)
	if not await until_landed(-7, 3.5, 9, 60):
		return fail("on the stone")
	if not await stand_at(8.0, 40):
		return fail("stand on it")
	await jump()
	hold(1)
	await apex(-40)
	await dash(Vector2i(1, -1))
	hold(1)
	return await until_landed(-15, 13.5, 25, 90) or fail("exit")


func _line(dir: int, count: int) -> bool:
	for i in count:
		if not await through(Vector2i(dir, 0), dir):
			return fail("line %d dir %d" % [i, dir])
	return true


func _hop() -> bool:
	if not await stand_at(-12.7):
		return fail("before the chimney")
	await jump()
	hold(1)
	if not await until(func() -> bool: return cell().x > -8.0, 90):
		return fail("over the chimney")
	hold(0)
	if not await until_landed(-13, -9, 0, 90):
		return fail("over the chimney")
	return true


func play_keeper() -> bool:
	if not await _hop():
		return false
	if not await run_and_jump_at(-0.5, 1):
		return fail("run")
	if not await until(below(-9.4), 90):
		return false
	if not await _line(1, 5):
		return false
	await dash(Vector2i(1, 0))
	hold(1)
	if not await drift(53.0, func() -> bool: return player().is_on_floor(), 90):
		return fail("plate 1")
	hold(-1)
	await jump()
	if not await until(func() -> bool: return vel().y > -60, 60):
		return false
	if not await snap(Vector2i(-1, -1), -1):
		return fail("first back")
	await wait(3)
	if not await _line(-1, 5):
		return false
	await dash(Vector2i(-1, 1))
	hold(-1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x < 0, 90):
		return fail("alcove")
	await run_to(-6.0, -1)
	await run_to(-10.6, -1)
	if not await kick_up(func() -> bool: return cell().y < -13.3 and absf(vel().x) > 20.0, -1, 300):
		return fail("chimney")
	hold(0)
	release("move_up")
	if not await until_landed(-13, -21, 0, 90):
		return fail("on top of the chimney")
	await stop()
	if cell().x < -11.0 and not await _hop():
		return false
	if not await run_and_jump_at(-0.5, 1):
		return fail("run")
	if not await until(below(-9.4), 90):
		return false
	if not await _line(1, 5):
		return false
	await dash(Vector2i(1, -1))
	hold(1)
	return await until(func() -> bool: return cell().x > 57 and player().is_on_floor(), 90) or fail("exit")


func _yoyo() -> bool:
	var k := slab(10.5, -4.5)
	if not await run_and_jump_at(-2.5, 1):
		return fail("run")
	if not await until(func() -> bool: return k.state == 1, 90):
		return fail("no trigger")
	await dash(Vector2i(-1, 0))
	if not await drift(6.5, is_dash_ready, 30):
		return fail("c1")
	for i in 5:
		if k.state >= 2 and k.travel > 90:
			break
		await dash(Vector2i(0, -1))
		if not await drift(6.5, is_dash_ready, 80):
			return fail("catch %d" % i)
	await dash(Vector2i(1, -1))
	hold(1)
	return await until(func() -> bool: return cell().x > 13.5 and player().is_on_floor(), 60) or fail("door")


func play_plug() -> bool:
	if not await _yoyo():
		return false
	var k := slab(67.5, -4.5)
	if not await run_and_jump_at(25.6, 1):
		return fail("run")
	await apex(-40)
	for i in 4:
		if not await through(Vector2i(1, 0), 1):
			return fail("c%d" % (i + 1))
	if not await slab_in(k, 1, 40):
		return fail("no trigger")
	if not await through(Vector2i(-1, 0), -1):
		return fail("c5")
	if not await through(Vector2i(-1, -1), -1):
		return fail("c6")
	if not await through(Vector2i(-1, -1), -1):
		return fail("c2 again")
	if not await through(Vector2i(1, 0), 1):
		return fail("c3 again")
	if not await through(Vector2i(1, 0), 1):
		return fail("c4 again")
	await dash(Vector2i(1, 0))
	hold(1)
	return await until(func() -> bool: return cell().x > 70 and player().is_on_floor(), 60) or fail("door")


func _after_a(a: Node2D, late: int) -> void:
	await until(func() -> bool: return not a.is_solid(), 60)
	await until(func() -> bool: return a.is_solid(), 60)
	await wait(late + 1)


func play_beat() -> bool:
	var a := nearest("PhaseBlock", Vector2(19.5, -3.5))
	if not await stand_at(-1.4):
		return fail("stand")
	await _after_a(a, 4)
	var said := await _beat_one()
	if said != "ok":
		return fail(said)
	if not await stand_at(25.7):
		return fail("stand 2")
	await _after_a(a, 24)
	said = await _beat_three()
	return said == "ok" or fail(said)


func _beat_one() -> String:
	await run_and_jump_at(-0.5, 1)
	await apex(-40)
	if not await through(Vector2i(1, 0), 1):
		return "c1"
	await dash(Vector2i(1, 0))
	hold(1)
	return "ok" if await until(func() -> bool: return cell().x > 25.4 and player().is_on_floor(), 60) else "gate 1"


func _beat_three() -> String:
	await run_and_jump_at(27.4, 1)
	await apex(-40)
	for i in 3:
		if not await through(Vector2i(1, 0), 1) or player().is_on_floor():
			return "c%d" % (i + 2)
	await dash(Vector2i(1, 0))
	hold(1)
	return "ok" if await until(func() -> bool: return cell().x > 61 and player().is_on_floor(), 60) else "gate 4"


func play_order() -> bool:
	if not await run_and_jump_at(-0.5, 1):
		return fail("run")
	await apex(-40)
	if not await through(Vector2i(1, -1), 1):
		return fail("crystal A")
	await dash(Vector2i(1, -1))
	hold(1)
	if not await drift(15.8, func() -> bool: return cell().x > 11.6 and cell().y < -11.5 and player().is_on_floor(), 90):
		return fail("high island")
	if not await run_to(18.6, 1):
		return fail("hole")
	if not await until_landed(11, 11.5, 25.5, 120):
		return fail("low island")
	if not await stand_at(18.9):
		return fail("low plate")
	if not await run_and_jump_at(20.6, 1):
		return fail("run 2")
	await apex(-40)
	if not await through(Vector2i(1, -1), 1):
		return fail("crystal C")
	await dash(Vector2i(1, -1))
	hold(1)
	if not await until_landed(0, 33.5, 48, 90):
		return fail("exit ledge")
	return await run_to(46, 1, 200) or fail("gate")
