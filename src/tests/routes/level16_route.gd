extends "res://tests/routes/level16_moves.gd"
## Level 16 "Rampart"

const PIT_WALL_STAND := 79.3
const ISLAND_GLIDE_END := 154.5
const SHAFT_WALL_STAND := 221.3


func _init() -> void:
	super("res://levels/level16/Level16.tscn")
	leg("shrine", _shrine)
	leg("bolt stairs", _bolt_stairs, Vector2(61.5, 20.75))
	leg("keys", _keys, Vector2(84.5, 20.75))
	leg("crossfire", _crossfire, Vector2(128.5, 18.75))
	leg("gatehouse", _gatehouse, Vector2(192.5, 20.75))


func _shrine() -> bool:
	return await play_shrine() and await walk_to_the_checkpoint()


func _bolt_stairs() -> bool:
	return await play_bolt_stairs() and await walk_to_the_checkpoint()


func _keys() -> bool:
	return await play_keys() and await walk_to_the_checkpoint()


func _crossfire() -> bool:
	return await play_crossfire() and await walk_to_the_checkpoint()


func _gatehouse() -> bool:
	return await play_gatehouse() and await run_on_to_the_checkpoint(1, 300)


func respawn_at(index: int) -> void:
	await super(index)
	player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.WARD))


func play_shrine(ward_range := WARD_RANGE) -> bool:
	var archer := quiller_near(Vector2(44.5, 19))
	if not await run_and_jump_at(26.6, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 29.0) or not await stand_at(31.0) or not await ward_the_bolt(ward_range):
		return false
	if not await until(func() -> bool: return not is_instance_valid(archer) or archer.is_queued_for_deletion(), 120):
		return fail("the quiller stands")
	if not await run_and_jump_at(32.8, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 42.0, 44.0):
		return fail("missed the floor past the pit")
	if not await run_and_jump_at(43.0, 1) or not await until_landed(19.0, 44.0, 56.5):
		return fail("missed the rampart")
	return await run_to(58.0, 1) and await until_landed(22.0, 57.0)


func play_bolt_stairs(lead := BAIT_LEAD) -> bool:
	hold(1)
	if not await until_landed(35.0, 66.0):
		return fail("missed the pit floor")
	if not await stand_at(PIT_WALL_STAND):
		return false
	var archer := quiller_near(Vector2(66.5, 35))
	var row := 35.0
	while row > 26.3:
		var peg := await bait_a_peg(archer, lead)
		if peg == null:
			return fail("no peg")
		if peg_row(peg) > row - 1.8:
			continue
		if not await climb_to(peg, PIT_WALL_STAND):
			return fail("missed a peg")
		row = cell().y
	await jump()
	hold(1)
	return await until_landed(22.0, 80.0)


func play_keys(ward_range := WARD_RANGE) -> bool:
	if not await run_and_jump_at(96.4, 1):
		return false
	hold(1)
	if not await glide_until(func() -> bool: return is_shot_close(ward_range), 200):
		return fail("no bolt while gliding")
	await ward()
	await glide_until(func() -> bool: return player().is_on_floor(), 200)
	if not await until_landed(22.0, 113.0) or not await run_and_jump_at(119.0, 1):
		return false
	hold(1)
	return await until_landed(20.0, 120.0, 124.0)


func play_crossfire() -> bool:
	hold(1)
	if not await until_warding(func() -> bool: return landed_on(22.0, 131.0) and cell().x >= 140.5, 300):
		return false
	await jump()
	hold(1)
	await glide_until(func() -> bool: return cell().x >= ISLAND_GLIDE_END, 200)
	if not await steer_warding(159.5, 22.0, 157.0, 161.0):
		return fail("missed the island")
	if not await stand_at(158.8):
		return false
	var spitter := level.find_child("Spitter*", true, false)
	var archer := quiller_near(Vector2(174.5, 20))
	var fallen := func() -> bool:
		return (not is_instance_valid(spitter) or spitter.is_queued_for_deletion()) and (not is_instance_valid(archer) or archer.is_queued_for_deletion())
	for i in 6:
		if fallen.call():
			break
		if not await ward_the_bolt():
			return false
		await until(func() -> bool: return fallen.call() or not flying_shots().is_empty(), 150)
	if not await run_and_jump_at(160.6, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 169.0) or not await run_and_jump_at(172.9, 1):
		return false
	hold(1)
	return await until_landed(22.0, 178.0)


func play_gatehouse(lead := BAIT_LEAD) -> bool:
	if not await run_and_jump_at(205.2, 1):
		return false
	hold(1)
	if not await until_landed(22.0, 210.0) or not await stand_at(SHAFT_WALL_STAND):
		return false
	var archer := quiller_near(Vector2(209.5, 19))
	var row := 22.0
	while row > 12.3:
		var peg := await bait_a_peg(archer, lead)
		if peg == null:
			return fail("no peg")
		if peg_row(peg) > row - 1.8:
			continue
		if not await climb_to(peg, SHAFT_WALL_STAND):
			return fail("missed a peg")
		row = cell().y
	await jump()
	hold(1)
	if not await until_landed(8.0, 222.0):
		return fail("missed the ledge")
	await stop()
	return await ward_the_bolt()
