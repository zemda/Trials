extends "res://tests/routes/level12_moves.gd"
## Level 14 "Blackwater"

const FLOOR := 110.0
const HIGH := 34.0
const HALL := 58.0
const SWARM_SIGHT_X := 32.5
const SHOT_DELAY := 0
const DASH_DELAY := 4
const CROSS_DELAY := 0
const FOLLOW_DELAY := 40
const CHECKPOINT_CELLS: Array[Vector2] = [
	Vector2(166.5, 108.75), Vector2(236.5, 108.75), Vector2(322.5, 108.75), Vector2(408.5, 108.75),
	Vector2(462.5, 32.75), Vector2(498.5, 32.75), Vector2(530.5, 32.75), Vector2(614.5, 56.75),
	Vector2(668.5, 44.75), Vector2(715.5, 11.75), Vector2(842.5, 33.75),
	Vector2(934.5, 25.75), Vector2(1168.5, 43.75),
]
const BANK := 42.0
const GALLOWS_ROPES: Array[float] = [1188.5, 1199.5, 1212.5, 1221.5, 1232.5, 1246.5, 1256.5]
const GALLOWS_TURNS: Array[int] = [1, 1, 1, 1, 1, 1, 1]
const GALLOWS_RELEASE: Array[float] = [35.0, 35.0, 35.0, 35.0, 35.0, 35.0, 35.0]
const NEST := 45.0
const NEST_LANTERNS: Array[float] = [959.5, 986.5, 1013.5, 1040.5, 1067.5, 1094.5, 1121.5, 1148.5]
const NEST_STANDS: Array[float] = [947.4, 972.5, 999.5, 1026.5, 1053.5, 1080.5, 1107.5, 1134.5]
const TUNNEL := 35.0
const LOWER_TUNNEL := 40.0
const SLAB := 27.0
const TOWER_FLOOR := 46.0
const TOWER_TOP := 13.0
const BRIDGE_ROW := 35.0
const TOWER_LANTERN_X := 706.5
const TOWER_CLIMB: Array = [
	[690.4, 692.6, 696.0, 40.0], [695.4, 697.6, 701.0, 37.0], 32.0,
	[702.6, 700.4, 696.0, 34.0], [697.6, 695.4, 691.0, 31.0], [690.4, 692.6, 696.0, 28.0], [695.4, 697.6, 701.0, 25.0], 20.0,
	[702.6, 700.4, 696.0, 22.0], [697.6, 695.4, 691.0, 19.0], [690.4, 692.6, 696.0, 16.0], [695.4, 697.6, 701.0, TOWER_TOP],
]


func _init() -> void:
	super("res://levels/level14/Level14.tscn")
	leg("causeway", _causeway)
	leg("bait and bridge", _bait_and_bridge, CHECKPOINT_CELLS[0])
	leg("the long bridge", _long_bridge, CHECKPOINT_CELLS[1])
	leg("planks", _planks, CHECKPOINT_CELLS[2])
	leg("reeds", _reeds, CHECKPOINT_CELLS[3])
	leg("lights one", _lights_one, CHECKPOINT_CELLS[4])
	leg("lights two", _lights_two, CHECKPOINT_CELLS[5])
	leg("lights three", _lights_three, CHECKPOINT_CELLS[6])
	leg("the drowned hall", _hall, CHECKPOINT_CELLS[7])
	leg("the tower", _tower, CHECKPOINT_CELLS[8])
	leg("the long glide", _long_glide, CHECKPOINT_CELLS[9])
	leg("the burrow", _burrow, CHECKPOINT_CELLS[10])
	leg("the nest", _nest, CHECKPOINT_CELLS[11])
	leg("the gallows", _gallows, CHECKPOINT_CELLS[12])


func _causeway() -> bool:
	return await play_causeway() and await play_two_swarms() and await play_posts() and await walk_to_the_checkpoint()


func _bait_and_bridge() -> bool:
	return await play_bait_and_bridge() and await walk_to_the_checkpoint()


func _long_bridge() -> bool:
	return await play_follow() and await play_long_bridge() and await walk_to_the_checkpoint()


func _planks() -> bool:
	return await play_planks() and await walk_to_the_checkpoint()


func _reeds() -> bool:
	return await play_reeds() and await walk_to_the_checkpoint()


func _lights_one() -> bool:
	return await play_lights(468.4, 482.5, 495.0) and await walk_to_the_checkpoint()


func _lights_two() -> bool:
	return await play_relay() and await walk_to_the_checkpoint()


func _lights_three() -> bool:
	return await play_bait_off_the_bridge() and await play_descent() and await walk_to_the_checkpoint()


func _hall() -> bool:
	return await play_hall()


func _tower() -> bool:
	return await play_tower() and await walk_to_the_checkpoint()


func _long_glide() -> bool:
	return await play_long_glide() and await walk_to_the_checkpoint()


func _burrow() -> bool:
	return await play_burrow()


func _nest() -> bool:
	return await play_nest() and await walk_to_the_checkpoint()


func _gallows() -> bool:
	return await play_gallows()


func light(lantern: Node2D) -> bool:
	if not await shoot(lantern.global_position + Vector2(0.0, -14.0)):
		return false
	var lit := await until(func() -> bool: return lantern.is_lit(), 90)
	await let_go()
	return lit or fail("the hook missed the lantern")


func play_causeway(delay := SHOT_DELAY, dash_delay := DASH_DELAY) -> bool:
	if not await run_to(SWARM_SIGHT_X):
		return false
	await stop(8 + delay)
	if not await light(nearest("Lantern", Vector2(46.5, 101.0))):
		return false
	if not await run_and_jump_at(57.4, 1) or not await until_landed(FLOOR, 66.0):
		return false
	return await play_dash_and_glide(dash_delay)


func play_dash_and_glide(delay := DASH_DELAY) -> bool:
	if not await run_to(73.2, 1):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(delay)
	await dash(1)
	return await steer_to(88.0, FLOOR, 86.0, 92.0) or fail("missed the far ledge")


func play_two_swarms(delay := 0) -> bool:
	if not await stand_at(96.0):
		return false
	if not await light(nearest("Lantern", Vector2(108.5, 100.0))):
		return false
	await stop(delay)
	if not await run_and_jump_at(103.4, 1) or not await until_landed(FLOOR, 110.0, 129.9):
		return fail("missed the pit under the swarms %s" % where())
	return true


func play_posts() -> bool:
	for step in [[127.0, 129.6, 135.5, 108.0], [134.4, 136.6, 142.5, 106.0], [141.4, 143.6, 149.0, 108.0], [148.4, 150.6, 158.5, FLOOR]]:
		if not await leap(step[0], step[1], step[2], step[3]):
			return fail("missed the post at %s %s" % [step[2], where()])
	return true


func play_bait_and_bridge(delay := CROSS_DELAY) -> bool:
	if not await run_to(191.0, 1):
		return false
	await stop(6)
	if not await light(nearest("Lantern", Vector2(204.5, 103.0))):
		return false
	await stop(delay)
	hold(1)
	return await until_landed(FLOOR, 218.0, 240.0, 200)


func play_follow(delay := FOLLOW_DELAY) -> bool:
	if not await stand_at(239.6):
		return false
	if not await light(nearest("Lantern", Vector2(255.5, 102.0))):
		return false
	await stop(delay)
	hold(1)
	return await until_landed(FLOOR, 260.0, 275.0, 240)


func play_long_bridge(delay := 0) -> bool:
	if not await run_to(287.0, 1):
		return fail("ran out of the first light %s" % where())
	await stop(1 + delay)
	if not await light(nearest("Lantern", Vector2(300.5, 101.0))):
		return false
	hold(1)
	return await until_landed(FLOOR, 312.0, 330.0, 240)


func play_planks() -> bool:
	if not await stand_at(330.5):
		return false
	for target in [334.5, 340.5, 345.5, 351.5, 356.0, 362.5, 368.5, 373.0, 379.5, 385.5, 391.0, 397.5, 402.0]:
		if not await hop_to(target):
			return fail("fell short of %s" % target)
		await stop(6)
		if target == 340.5 and not await stand_at(342.4):
			return false
		if target == 356.0 and not await stand_at(358.2):
			return false
		if target == 373.0 and not await stand_at(374.5):
			return false
		if target == 391.0 and not await stand_at(392.4):
			return false
	return true


func play_reeds() -> bool:
	if not await climb_the_chimney():
		return false
	release("move_up")
	if not await leap(427.0, 431.4, 435.5, 85.0):
		return fail("missed the lantern ledge %s" % where())
	for step in [[434.4, 437.0, 441.5, 82.0], [442.6, 440.4, 434.5, 79.0], [433.4, 436.4, 441.5, 76.0], [442.6, 440.4, 434.0, 73.0]]:
		if not await leap(step[0], step[1], step[2], step[3]):
			return fail("missed the reed at %s %s" % [step[2], where()])
	return await play_rope() and await play_swarm_band()


func climb_the_chimney() -> bool:
	if not await leap(430.0, 437.4, 441.5, 107.0) or not await leap(442.6, 440.4, 434.5, 104.0) or not await leap(435.6, 433.4, 429.0, 101.0):
		return fail("missed the reeds at the bottom %s" % where())
	if not await stand_at(424.9):
		return false
	hold(-1)
	await wall_climb(func() -> bool: return cell().y < 87.5)
	if not await steer_to(429.0, 88.0, 426.0, 431.9):
		return fail("missed the top of the chimney %s" % where())
	return true


func play_rope() -> bool:
	release("move_up")
	if not await stand_at(431.0) or not await run_and_jump_at(434.0, 1):
		return false
	var rope: Rope = nearest("Rope", Vector2(437.5, 58.0))
	if not await grab(rope):
		return fail("missed the rope %s" % where())
	if not await climb(rope, 44.0):
		return fail("could not climb the rope %s" % where())
	await jump_off_rope(1)
	hold(1)
	return await until_landed(59.0, 439.0, 443.9, 120) or fail("missed the ledge off the rope %s" % where())


func play_swarm_band() -> bool:
	if not await stand_at(444.0):
		return false
	if not await light(nearest("Lantern", Vector2(430.5, 53.0))):
		return false
	if not await stand_at(446.5):
		return false
	hold(1)
	await wall_climb(func() -> bool: return cell().y < 38.5)
	if not await steer_to(443.0, 39.0, 436.0, 445.9):
		return fail("missed the top of the second chimney %s" % where())
	return await dash_up_to_the_top()


func dash_up_to_the_top(delay := 0) -> bool:
	release("move_up")
	if not await stand_at(444.4):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > -10.0, 60)
	await wait(delay)
	await dash(0, -1)
	return await steer_to(452.0, HIGH, 448.0, 470.0) or fail("missed the top %s" % where())


## a short run from `back` and a jump at `edge` onto the step around `target`
func leap(back: float, edge: float, target: float, row: float) -> bool:
	release("move_up")
	if not await stand_at(back) or not await run_and_jump_at(edge):
		return false
	for i in 150:
		steer(target)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			break
	hold(0)
	return landed_on(row, floorf(target) - 1.0, floorf(target) + 1.9)


func play_lights(from_x: float, lantern_x: float, landing_x: float, delay := 0) -> bool:
	if not await stand_at(from_x):
		return false
	if not await light(nearest("Lantern", Vector2(lantern_x, 27.0))):
		return false
	await stop(delay)
	hold(1)
	return await until_landed(HIGH, landing_x, INF, 200)


func play_descent() -> bool:
	hold(1)
	if not await until_landed(37.0, 573.0, 586.9, 120):
		return fail("missed the first peat floor %s" % where())
	for floor_at in [[584.0, 41.0], [576.0, 45.0]]:
		if not await slam_through(floor_at[0]) or not await until_landed(floor_at[1], 573.0, 586.9, 120):
			return fail("the slam did not break through to row %s %s" % [floor_at[1], where()])
	return await play_glide()


func slam_through(at_x: float) -> bool:
	if not await stand_at(at_x):
		return false
	await jump()
	release("move_up")
	await wait(4)
	await slam()
	return true


func play_glide(delay := 0) -> bool:
	if not await slam_through(583.0):
		return false
	await until(func() -> bool: return cell().y > 46.6, 60)
	await wait(delay)
	hold(1)
	await glide_until(func() -> bool: return cell().x > 604.0)
	return await until_landed(HALL, 603.0, 617.0, 120) or fail("missed the hall floor %s" % where())


func swarms_gathered_at(lantern: Node2D, area: Rect2) -> bool:
	for swarm: MothSwarm in all_of("MothSwarm"):
		if area.has_point(swarm.global_position) and swarm.global_position.distance_to(lantern.global_position) > 3.0 * T:
			return false
	return true


func play_hall(delay := 0) -> bool:
	if not await stand_at(615.3):
		return false
	var bait := nearest("Lantern", Vector2(608.5, 58.0))
	if not await light(bait):
		return false
	if not await until(func() -> bool: return swarms_gathered_at(bait, Rect2(600 * T, 30 * T, 80 * T, 30 * T)), 600):
		return fail("the hall swarms never came to the bait")
	await stop(delay)
	if not await leap(615.0, 617.6, 624.5, HALL):
		return fail("fell in the first pool %s" % where())
	if not await leap(628.0, 631.4, 638.0, HALL):
		return fail("fell in the second pool %s" % where())
	for step in [[637.6, 639.6, 643.0, 55.0], [642.4, 644.6, 648.0, 52.0], [647.4, 649.6, 653.0, 49.0], [652.4, 654.6, 659.0, 46.0]]:
		if not await leap(step[0], step[1], step[2], step[3]):
			return fail("missed the stair at %s %s" % [step[2], where()])
	return await run_on_to_the_checkpoint(1)


func play_tower(delay := 0) -> bool:
	if not await stand_at(689.0):
		return false
	if not await light(nearest("Lantern", Vector2(TOWER_LANTERN_X, 44.0))):
		return false
	if not await leap(684.5, 688.0, 691.0, 43.0):
		return fail("missed the first board %s" % where())
	for step in TOWER_CLIMB:
		if step is float:
			await stop(delay)
			if not await light(nearest("Lantern", Vector2(TOWER_LANTERN_X, step))):
				return false
		elif not await leap(step[0], step[1], step[2], step[3]):
			return fail("missed the board on row %s %s" % [step[3], where()])
	return true


func play_long_glide(delay := 0) -> bool:
	if not await stand_at(716.0) or not await run_and_jump_at(721.6 + delay * 0.1):
		return false
	if not await glide_until(func() -> bool: return cell().x > 814.0 or cell().y > BRIDGE_ROW + 1.0, 900):
		return fail("the glide came down short %s" % where())
	hold(1)
	if not await until_landed(BRIDGE_ROW, 810.0, 836.0, 120):
		return fail("missed the lantern bridge %s" % where())
	return true


func play_relay(delay := 0) -> bool:
	if not await stand_at(500.6):
		return false
	if not await light(nearest("Lantern", Vector2(506.5, 27.0))):
		return false
	if not await stand_at(511.0 + delay * 0.1):
		return fail("the first light did not hold the bridge %s" % where())
	if not await light(nearest("Lantern", Vector2(519.5, 27.0))):
		return false
	hold(1)
	return await until_landed(HIGH, 527.0, INF, 200) or fail("the relay dropped me %s" % where())


func play_bait_off_the_bridge(delay := 0) -> bool:
	if not await stand_at(527.4):
		return false
	var bait := nearest("Lantern", Vector2(519.5, 27.0))
	if not await light(bait):
		return false
	if not await until(func() -> bool: return swarms_gathered_at(bait, Rect2(510 * T, 20 * T, 50 * T, 16 * T)), 600):
		return fail("the bridge swarm never left for the bait")
	await stop(delay)
	hold(1)
	return await until_landed(HIGH, 559.0, INF, 240) or fail("the third bridge dropped me %s" % where())


func dash_over(edge: float, delay := 0) -> bool:
	if not await run_to(edge - 0.4 + delay * 0.1, 1):
		return false
	await dash(1)
	return await until_landed(TUNNEL, edge + 6.0, edge + 14.0, 90) or fail("fell in the sump at %s %s" % [edge, where()])


func play_burrow(delay := 0) -> bool:
	for edge in [857.0, 871.0]:
		if not await dash_over(edge):
			return false
	if not await slam_through(889.0) or not await until_landed(LOWER_TUNNEL, 886.0, 899.0, 120):
		return fail("the slam did not break into the lower tunnel %s" % where())
	if not await stand_at(898.4) or not await light(nearest("Lantern", Vector2(913.5, 40.0))):
		return false
	await stop(delay)
	if not await run_to(925.5, 1, 240):
		return fail("the lantern bridge dropped me %s" % where())
	await stop()
	if not await wall_climb(func() -> bool: return cell().y < SLAB - 0.5 or (player().is_on_floor() and cell().y < SLAB + 0.1)):
		return false
	if not await steer_to(930.0, SLAB, 927.0, 940.0):
		return fail("missed the top of the bank %s" % where())
	return await walk_to_the_checkpoint()


func play_nest(delay := 0) -> bool:
	if not await stand_at(939.6):
		return false
	hold(1)
	await until(func() -> bool: return not player().is_on_floor(), 60)
	if not await steer_to(943.5, NEST, 941.0, 947.9, 240):
		return fail("missed the floor of the nest %s" % where())
	for i in NEST_LANTERNS.size():
		if not await stand_at(NEST_STANDS[i]):
			return fail("the walk under lantern %d dropped me %s" % [i, where()])
		var lantern := nearest("Lantern", Vector2(NEST_LANTERNS[i], 37.0))
		if not await light(lantern):
			return false
		if i == 0 and not await until(func() -> bool: return swarms_gathered_at(lantern, Rect2(945 * T, 25 * T, 110 * T, 22 * T)), 900):
			return fail("the nest swarms never came to the first lantern")
		await stop(delay if i == 0 else 0)
	return true


func play_gallows(release_offset := 0.0, offset_rope := -1) -> bool:
	release("move_up")
	if not await stand_at(1175.0) or not await run_and_jump_at(1179.6, 1):
		return false
	for i in GALLOWS_ROPES.size():
		var rope: Rope = nearest("Rope", Vector2(GALLOWS_ROPES[i], 33.0))
		hold(1)
		await until(func() -> bool: return cell().x > GALLOWS_ROPES[i] - 1.5 or player().is_on_floor(), 120)
		if not await grab(rope):
			return fail("missed rope %d %s" % [i + 1, where()])
		if not await climb(rope, 96.0):
			return fail("could not slide down rope %d %s" % [i + 1, where()])
		if not await pump_and_let_go(rope, GALLOWS_TURNS[i], GALLOWS_RELEASE[i] + (release_offset if offset_rope < 0 or offset_rope == i else 0.0)):
			return fail("could not swing off rope %d %s" % [i + 1, where()])
	hold(1)
	if not await until_landed(BANK, 1264.0, INF, 180):
		return fail("missed the far bank %s" % where())
	return await run_on_to_the_checkpoint(1)


func swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


func pump_and_let_go(rope: Rope, turns: int, release_deg: float, direction := 1, max_frames := 900) -> bool:
	var turned := 0
	var last_sign := 0
	var previous := INF
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		if moving != 0:
			if last_sign != 0 and moving != last_sign:
				turned += 1
			last_sign = moving
		hold(moving if moving != 0 else direction)
		var angle := swing_angle(rope) * direction
		var below := absf(angle) < 90.0 and absf(previous) < 90.0
		if turned >= turns and moving == direction and below and previous < release_deg and angle >= release_deg:
			await jump_off_rope(direction)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false
