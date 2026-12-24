extends "res://tests/routes/level09_moves.gd"
## Level 9, the first gallery: down the sump, round the rail, up the drawers


func play_sump() -> bool:
	hold(1)
	await run_to(-0.2, 1)
	if not await drift(4.4, below(14.0)):
		return false
	if not await through(Vector2i(1, 0), 1):
		return fail("crystal 1")
	if not await through(Vector2i(0, -1), 0):
		return fail("crystal 2")
	await apex(-40)
	await dash(Vector2i(1, -1))
	hold(1)
	if not await until_landed(4, 19, 25, 90):
		return fail("island")
	await run_to(25.2, 1)
	if not await drift(28.8, below(12.4)):
		return false
	if not await through(Vector2i(1, 0), 1):
		return fail("crystal 3")
	if not await through(Vector2i(0, -1), 0):
		return fail("crystal 4")
	await apex(-40)
	await dash(Vector2i(1, -1))
	hold(1)
	if not await until_landed(2, 43, 57, 90):
		return fail("end")
	await run_to(56.8, 1)
	if not await drift(61.4, below(16.0)):
		return false
	if not await through(Vector2i(1, 0), 1):
		return fail("crystal 5")
	if not await through(Vector2i(0, -1), 0):
		return fail("crystal 6")
	await apex(-40)
	await dash(Vector2i(1, -1))
	if not await drift(84.0, is_dash_ready):
		return fail("crystal 7")
	if not await through(Vector2i(1, 0), 1):
		return fail("crystal 8")
	if not await through(Vector2i(0, -1), 0):
		return fail("crystal 9")
	await apex(-40)
	await dash(Vector2i(1, -1))
	hold(1)
	return await until_landed(8, 99, 109, 90) or fail("end 2")


func play_rail() -> bool:
	var rail := nearest("RailHook", Vector2(4.5, -9.5)) as Node2D
	if not await stand_at(-1.5):
		return fail("stand")
	if not await catch(rail):
		return false
	if not await ride(rail, func() -> bool: return car(rail).x > 24.0):
		return false
	hold(0)
	if not await until(below(-0.8), 90):
		return fail("drop")
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until(func() -> bool: return cell().x > 17.6, 40):
		return fail("under")
	if not await catch(rail):
		return false
	if not await ride(rail, func() -> bool: return car(rail).x > 41.0):
		return false
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until_landed(-13, 29.5, 34.5, 90):
		return fail("top")
	await run_to(33.2, 1)
	await stop()
	if not await catch(rail):
		return false
	if not await ride(rail, func() -> bool: return car(rail).x > 53.2):
		return false
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(-6, 59.5, 67, 90) or fail("end")


func play_drawers() -> bool:
	for part: Callable in [_drawer0, _drawer1, _drawer2, _drawer3]:
		if not await part.call():
			return false
	return true


func _drawer0() -> bool:
	var k := slab(18, -6.5)
	if not await stand_at(9.5):
		return fail("stand")
	await jump()
	if not await slab_in(k, 1, 60):
		return fail("no trigger")
	if not await slab_in(k, 3, 120):
		return fail("no rest")
	if not await stand_at(4.4):
		return fail("stand 2")
	if not await up_over(1, -7.5):
		return fail("back")
	if not await stand_at(11.0):
		return fail("stand 3")
	return await up_over(1, -16) or fail("top")


func _drawer1() -> bool:
	var k := slab(23, -13.5)
	await run_to(31.2, 1)
	hold(0)
	if not await until(below(-12.8), 60):
		return fail("fall")
	await dash(Vector2i(-1, -1))
	hold(-1)
	if not await until_landed(-16, 20, 31.4, 90):
		return fail("home")
	await stop()
	if not await slab_in(k, 3, 90):
		return fail("ram %d" % k.state)
	if not await run_and_jump_at(45.3, 1):
		return fail("run")
	await apex(-60)
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(-16, 59.5, 73, 90) or fail("far")


func _drawer2() -> bool:
	var k := slab(112, -14.5)
	if not await run_and_jump_at(72.5, 1):
		return fail("run")
	await apex(-60)
	if not await through(Vector2i(1, 0), 1):
		return fail("crystal")
	if not await slab_in(k, 1, 60):
		return fail("no trigger")
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor(), 90):
		return fail("back")
	if not await run_and_jump_at(103.6, 1):
		return fail("run 2")
	return await until_landed(-17, 104.5, 127, 60) or fail("door")


func _stair(k: Crusher, call_x: float, up_x: float, dir: int, row: float) -> bool:
	if k.state == 0:
		if not await stand_at(call_x):
			return fail("call")
		await jump()
		if not await slab_in(k, 1, 60):
			return fail("no trigger")
	if not await slab_in(k, 3, 120):
		return fail("no rest")
	if not await stand_at(up_x):
		return fail("under")
	return await up_over(dir, row) or fail("step %.0f" % row)


func _drawer3() -> bool:
	if not await _stair(slab(131, -22.5), 118.3, 117.4, 1, -23.5):
		return false
	if not await _stair(slab(108, -29.5), 120.8, 121.6, -1, -30.5):
		return false
	if not await _stair(slab(131, -36.5), 118.3, 117.4, 1, -37.5):
		return false
	if not await _stair(slab(108, -43.5), 120.8, 121.6, -1, -44.5):
		return false
	if not await stand_at(117.6):
		return fail("last")
	await run_and_jump_at(119.8, 1)
	await apex(-60)
	await dash(Vector2i(1, -1))
	hold(1)
	return await until_landed(-52, 126, 139, 90) or fail("exit")
