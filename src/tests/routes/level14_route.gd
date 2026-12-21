extends "res://tests/routes/level12_moves.gd"
## Level 14 "Blackwater"

const SWARM_SIGHT_X := 32.5
const SHOT_DELAY := 0
const DASH_DELAY := 4
const CROSS_DELAY := 0


func _init() -> void:
	super("res://levels/level14/Level14.tscn")
	leg("causeway", _causeway)
	leg("bait and bridge", _bait_and_bridge, Vector2(88.5, 20.75))
	leg("planks", _planks, Vector2(140.5, 20.75))
	leg("reeds", _reeds, Vector2(194.5, 20.75))
	leg("lights one", _lights_one, Vector2(224.5, 8.75))
	leg("lights two", _lights_two, Vector2(266.5, 8.75))
	leg("lights three", _lights_three, Vector2(298.5, 8.75))


func _causeway() -> bool:
	return await play_causeway() and await walk_to_the_checkpoint()


func _bait_and_bridge() -> bool:
	return await play_bait_and_bridge() and await walk_to_the_checkpoint()


func _planks() -> bool:
	return await play_planks() and await walk_to_the_checkpoint()


func _reeds() -> bool:
	return await play_reeds() and await walk_to_the_checkpoint()


func _lights_one() -> bool:
	return await play_lights(236.4, 250.5, 263.0) and await walk_to_the_checkpoint()


func _lights_two() -> bool:
	return await play_lights(269.6, 282.5, 295.0) and await walk_to_the_checkpoint()


func _lights_three() -> bool:
	return await play_lights(301.6, 314.5, 327.0) and await play_stairs() and await run_on_to_the_checkpoint(1)


func light(lantern: Node2D) -> bool:
	if not await shoot(lantern.global_position + Vector2(0.0, -14.0)):
		return false
	var lit := await until(func() -> bool: return lantern.is_lit(), 90)
	await let_go()
	return lit or fail("the hook missed the lantern")


func play_causeway(delay := SHOT_DELAY) -> bool:
	if not await run_to(SWARM_SIGHT_X):
		return false
	await stop(8 + delay)
	if not await light(nearest("Lantern", Vector2(46.5, 13.0))):
		return false
	if not await run_and_jump_at(57.4, 1) or not await until_landed(22.0, 66.0):
		return false
	return await play_dash_and_glide()


func play_dash_and_glide(delay := DASH_DELAY) -> bool:
	if not await run_to(73.2, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(delay)
	await dash(1)
	return await steer_to(88.0, 22.0, 86.0, 92.0) or fail("missed the far ledge")


func play_bait_and_bridge(delay := CROSS_DELAY) -> bool:
	if not await run_to(91.0, 1):
		return false
	await stop(6)
	if not await light(nearest("Lantern", Vector2(104.5, 15.0))):
		return false
	await stop(delay)
	hold(1)
	return await until_landed(22.0, 118.0, 200)


func play_planks() -> bool:
	if not await stand_at(149.5):
		return false
	for target in [153.5, 159.5, 164.5, 170.5, 175.0, 181.5, 187.5, 192.0]:
		if not await hop_to(target):
			return fail("fell short of %s" % target)
		await stop(6)
		if target == 159.5 and not await stand_at(161.4):
			return false
		if target == 175.0 and not await stand_at(177.2):
			return false
	return true


func play_lights(from_x: float, lantern_x: float, landing_x: float, delay := 0) -> bool:
	if not await stand_at(from_x):
		return false
	if not await light(nearest("Lantern", Vector2(lantern_x, 2.5))):
		return false
	await stop(delay)
	hold(1)
	return await until_landed(10.0, landing_x, INF, 200)


func play_stairs() -> bool:
	if not await stand_at(328.0) or not await light(nearest("Lantern", Vector2(338.5, 2.5))):
		return false
	for step_to in [[336.3, 338.0, 9.0], [338.6, 341.0, 8.0], [342.4, 347.0, 6.0]]:
		if not await stand_at(step_to[0]) or not await hop_to(step_to[1]) or not landed_on(step_to[2]):
			return fail("missed the step at %s" % step_to[1])
	return true


func play_reeds(steps := 4) -> bool:
	for step_to in [[207.3, 1, 212.0, 19.0], [210.3, -1, 203.0, 16.0], [205.7, 1, 211.0, 13.0], [213.4, 1, 218.0, 10.0]].slice(0, steps):
		if not await run_to(step_to[0], step_to[1]):
			return false
		if not await hop_to(step_to[2]) or not landed_on(step_to[3]):
			return fail("missed the ledge at %s" % step_to[2])
		if step_to[3] == 19.0:
			await run_to(213.5, 1)
	return true
