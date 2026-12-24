extends "res://tests/routes/level02_ruin.gd"
## Level 2

const ASSASSIN := "Enemies/Assassin"
const ROPE_ONE := Vector2(55, -15)
const CLIMB_ROPES: Array[Vector2] = [Vector2(112, -33), Vector2(124, -39), Vector2(136, -44)]
const ROPE_FIVE := Vector2(240, -56)
const FLOOR := -13.0
const WALL_TOP := -22.0
const CHIMNEY_TOP := -51.0
## px between the player and the Assassin when the jump into its blast starts
const BLAST_JUMP_GAP := 60.0
## swing angle past the bottom where the hand-over-hand ropes are let go
const ROPE_RELEASE_DEG := 25.0
const LAST_ROPE_RELEASE_DEG := 22.0
const TOWER_RELEASE_DEG := 20.0
const PUMP_TURNS := 6
## lift one's x on its low run when the run up to it starts, its height on the left and progress along its path
## when the jump off it starts
const LIFT_ONE_GO := 272.7
const LIFT_ONE_OFF := -76.0
const LIFT_ONE_JUMP := 413.0
const LIFT_TWO_GO := 263.8
const TELEPORT_ROUNDS := 8
## [stand at, jump at, steer to, landing row, min x, max x], the last two pass under lift one's low run
const TOWER_STEPS := [
	[261.35, 261.2, 258.5, -55.0, 257.5, 259.5],
	[257.7, 259.1, 264.5, -58.0, 263.5, 265.5],
	[264.8, 263.7, 257.8, -62.0, 257.0, 259.5],
	[257.5, 258.7, 264.0, -66.0, 262.5, 265.5],
	[263.5, 264.8, 271.5, -64.0, 270.0, 273.0],
	[270.5, 272.7, 278.6, -68.0, 278.0, 279.5],
]
const BLOCK_TO_PAIR := [266.15, 266.9, 270.0, -80.0, 268.6, 271.4]


func _init() -> void:
	super("res://levels/level02/Level02.tscn")
	retry_limit = 4
	leg("spawn", _to_the_tower, SPAWN, _walk_into_spikes.bind(81.0))
	leg("checkpoint two", _third, Vector2(260.5, -52.2), _walk_into_spikes.bind(283.0))
	new_leg("down the shaft and over a wave", _rooms.bind([_change_places, _let_go, _not_yet, _with_the_wave]), Vector2(290, -134))
	new_leg("back and up through the middle", _rooms.bind([_against_the_wave, _relay, _here_and_there, _wrong_doors, _clear_the_table]), Vector2(446, -27))
	new_leg("fetch it", _rooms.bind([_fetch_it]), Vector2(364, -69))
	new_leg("over the roofs", _rooms.bind([_the_lid, _hold_on, _on_its_head, _through_the_wall, _the_well, _sinking_stairs]), Vector2(358, -77))
	new_leg("the powder trail", _rooms.bind([_powder_trail]), Vector2(543, -128))


## every room in turn, the last leg ends at the exit, the others run on to their flag
func _rooms(rooms: Array) -> bool:
	for room: Callable in rooms:
		if not (await room.call() and (level.is_completed() or not interrupted())):
			return fail(room.get_method().trim_prefix("_").replace("_", " "))
	return level.is_completed() or await walk_to_the_checkpoint()


func _to_the_tower() -> bool:
	return await _first() and await _second()


func _first() -> bool:
	return await _blast_onto_the_seesaws() and await _seesaws_to_the_rope() and await _rope_to_the_stairs() \
			and await _up_the_steps() and await _over_the_floor_spikes() and await _blast_up_the_wall() \
			and await _onto_the_cactus() and await _up_the_ropes() and await _across_to_the_column() \
			and await _wall_jump_to_the_flag()


func _blast_onto_the_seesaws() -> bool:
	await wait_at_the_start(60)
	hold(1)
	await run_to(-21.6)
	await jump()
	release("move_up")
	hold(0)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y < -10.0 and not player().is_in_knockback(), 200):
		return fail("the first blast threw nowhere")
	await stand_at(0.8)
	return await hop_to(8.0) and landed_on(-9.0, 7.0, 9.5) or fail("missed the ledge before the seesaws")


## the Assassin chases whoever it sees, so it has to start low and left of the stairs or it waits there
func _seesaws_to_the_rope() -> bool:
	var enemy: Node2D = level.get_node(ASSASSIN)
	var last_x := [enemy.global_position.x]
	var low_and_left := func() -> bool:
		var x := enemy.global_position.x
		var settled: bool = x <= last_x[0] + 0.1
		last_x[0] = x
		return settled and x / T <= 58.6 and enemy.global_position.y / T > -3.0
	await until(low_and_left, 1500)
	hold(-1)
	await run_to(7.2)
	hold(1)
	for i in 600:
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if player().is_on_floor() and cell().x > 8.8:
			var plank := nearest("Plank", cell())
			if cell().x >= plank.global_position.x / T + 0.8:
				await jump()
		if cell().x > 50.0:
			break
	release("move_up")
	return await grab(nearest("Rope", ROPE_ONE)) or fail("missed rope one")


## only the catch swings fast enough to reach the stairs
func _rope_to_the_stairs() -> bool:
	hold(1)
	await jump_off_rope(1)
	return await until(func() -> bool: return player().is_on_floor(), 150) and cell().x > 69.5 or fail("short of the stairs")


## past each step face the right key comes off so the hop dies down before the floor spikes
func _up_the_steps() -> bool:
	hold(1)
	for i in 240:
		if player().is_on_floor():
			if cell().y < FLOOR + 0.5 and cell().x > 73.6:
				return true
			await jump()
			hold(1)
		elif cell().x > 73.6:
			hold(0)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
	return fail("stuck on the steps")


func _over_the_floor_spikes() -> bool:
	await run_and_jump_at(76.8, 1)
	return await until_landed(FLOOR, 84.0, 98.0, 120) or fail("over the floor spikes")


## runs at the Assassin and jumps a few ticks before it goes off, the blast throws up and back over the wall
func _blast_up_the_wall() -> bool:
	var enemy: Node2D = level.get_node_or_null(ASSASSIN)
	if enemy == null:
		return fail("the Assassin went off early")
	await stand_at(97.8)
	var gap := func() -> float: return player().global_position.x - enemy.global_position.x
	if not await until(func() -> bool: return gap.call() < 96.0, 900):
		return fail("the Assassin never came")
	hold(-1)
	if not await until(func() -> bool: return gap.call() < BLAST_JUMP_GAP, 120):
		return fail("never closed on the Assassin")
	press("move_up")
	if not await until(func() -> bool: return player().is_in_knockback(), 30):
		return fail("no blast")
	hold(1)
	return await until_landed(WALL_TOP, 99.5, 108.5, 120) or fail("blast short of the wall top")


func _onto_the_cactus() -> bool:
	await stand_at(108.0)
	return await hop_to(110.4) and landed_on(-26.0, 109.6, 110.9) or fail("onto the cactus")


## each rope is caught falling, then pumped from its end and let go on the upswing
func _up_the_ropes() -> bool:
	var rope: Rope = nearest("Rope", CLIMB_ROPES[0])
	hold(1)
	await jump()
	if not await grab(rope):
		return fail("missed rope two")
	for next_at in CLIMB_ROPES.slice(1):
		var next: Rope = nearest("Rope", next_at)
		if not await _swing_off(rope, ROPE_RELEASE_DEG):
			return fail("swinging off a climbing rope")
		await until(func() -> bool: return not rope.is_in_reach(player()), 60)
		if not await grab(next):
			return fail("missed the rope at %s" % next_at)
		rope = next
	if not await _swing_off(rope, LAST_ROPE_RELEASE_DEG):
		return fail("swinging off rope four")
	hold(1)
	return await until_landed(-43.0, 147.5, 152.0, 150) or fail("short of the column")


func _swing_off(rope: Rope, release_deg: float) -> bool:
	if not await climb(rope, rope.max_held_length()):
		return false
	var turns := 0
	var last_way := 0
	var previous := INF
	for i in 900:
		var way := signi(roundi(player().velocity.x / 5.0))
		if way != 0:
			turns += 1 if last_way != 0 and way != last_way else 0
			last_way = way
		hold(way if way != 0 else 1)
		var offset := Rope.hands_of(player()) - rope.global_position
		var angle := rad_to_deg(atan2(offset.x, offset.y))
		if turns >= PUMP_TURNS and way == 1 and previous < release_deg and angle >= release_deg:
			await jump_off_rope(1)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false


func _across_to_the_column() -> bool:
	await run_and_jump_at(151.1, 1)
	if not await _steer_down(155.0, -43.0, 154.0, 156.0):
		return fail("onto the small ledge")
	return await _leap([154.3, 155.7, 162.3, -46.0, 161.6, 163.0]) or fail("up the steps under the column")


## from the low step a jump touches the column, the wall jump off it reaches the flag
func _wall_jump_to_the_flag() -> bool:
	if not await _leap([162.15, 162.85, 165.0, -49.0, 164.4, 165.4]):
		return fail("onto the low step by the column")
	await stop(10)
	hold(-1)
	await jump()
	if not await until(func() -> bool: return player().is_on_wall_only(), 60):
		return fail("never touched the column")
	hold(1)
	await _steer_down(167.4, -55.0, 166.0, 169.0)
	await stop(10)
	return landed_on(-55.0, 166.0, 169.0) or fail("off the flag ledge")


## [stand at, jump at, steer to, landing row, landing min x, landing max x]
func _leap(hop: Array) -> bool:
	await stand_at(hop[0])
	await run_and_jump_at(hop[1])
	return await _steer_down(hop[2], hop[3], hop[4], hop[5])


func _steer_down(target_x: float, row: float, min_x: float, max_x: float) -> bool:
	for i in 150:
		steer(target_x)
		await step()
		release_jump_after_the_peak()
		if interrupted() or (i > 3 and player().is_on_floor()):
			break
	hold(0)
	return landed_on(row, min_x, max_x)


## a player stranded alive further on falls back to a floor with spikes on it, walking into them starts the leg over
func _walk_into_spikes(spikes_x: float) -> bool:
	for i in 1800:
		hold(1 if cell().x < spikes_x else -1)
		await step()
		if deaths > 0:
			return true
	return false


func _second() -> bool:
	return await _drop_to_the_spring() and await _up_the_chimney() and await _over_the_hanging_plank() \
			and await _rope_five_into_the_tower()


## the gap to the spiked ledge is too wide, the way on is down beside the spring and back up the chimney
func _drop_to_the_spring() -> bool:
	await stand_at(166.4)
	await run_and_jump_at(168.4, 1)
	if not await until_landed(-22.0, 189.0, 199.0, 150):
		return fail("down beside the spring")
	hold(1)
	if not (await until(func() -> bool: return player().velocity.y < -300.0, 120) and await until_landed(-28.0, 198.0, 212.9, 180)):
		return fail("thrown back onto the low platform %s" % where())
	await run_to(211.8, 1, 120)
	await stop(20)
	return true


## wall jumps between the dashed walls, turning at each wall touched
func _up_the_chimney() -> bool:
	press("move_up")
	hold(1)
	await wait(2)
	for i in 1200:
		await step()
		if interrupted():
			return false
		if cell().y < CHIMNEY_TOP - 0.6:
			hold(1)
			if cell().x > 215.5:
				release_jump_after_the_peak()
		elif player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			if normal != 0:
				hold(0)
				await between_ticks()
				hold(normal)
		if landed_on(CHIMNEY_TOP, 215.0, 219.0):
			await stop()
			return true
	return fail("up the chimney")


## a short hop lands on the plank already moving, and it is jumped off before it tips
func _over_the_hanging_plank() -> bool:
	var plank := nearest("Plank", Vector2(223, -52))
	await stand_at(215.6)
	hold(1)
	await run_to(218.5)
	press("move_up")
	await wait(3)
	release("move_up")
	await until(func() -> bool: return not player().is_on_floor(), 10)
	if not await until(func() -> bool: return player().is_on_floor(), 60) or cell().y > -51.5:
		return fail("onto the hanging plank")
	await until(func() -> bool: return cell().x >= plank.global_position.x / T + 0.8 or not player().is_on_floor(), 30)
	await jump()
	return await _steer_down(231.8, -51.0, 230.3, 233.0) or fail("onto the ledge before rope five")


func _rope_five_into_the_tower() -> bool:
	await stand_at(230.6)
	await run_and_jump_at(232.8, 1)
	var rope: Rope = nearest("Rope", ROPE_FIVE)
	if not (await grab(rope) and await _swing_off(rope, TOWER_RELEASE_DEG) and await until_landed(-47.0, 254.0, 256.5, 150)):
		return fail("off rope five into the tower mouth %s" % where())
	if not await run_on_to_the_checkpoint(1, 120):
		return false
	await stop(20)
	return true


## the unlucky side of the teleport drops back through the lifts, so the climb from lift two repeats until lucky
func _third() -> bool:
	for i in TOWER_STEPS.size():
		if i == 4:
			await until(func() -> bool: return absf(_platform(1).get_progress() - 500.0) < 200.0, 1200)
		if not await _leap(TOWER_STEPS[i]):
			return fail("up the tower steps %s" % where())
	if not (await _onto_lift_one() and await _lift_one_to_the_block()):
		return false
	for i in TELEPORT_ROUNDS:
		if not (await _onto_lift_two() and await _lift_two_to_the_ledge() and await _ledge_to_the_teleport()):
			return false
		if cell().y < -120.0:
			return await _happy_ledge_to_the_doorway()
		await until(func() -> bool: return player().is_on_floor() and cell().y > -101.0, 120)
	return fail("unlucky at the teleport %d times running" % TELEPORT_ROUNDS)


func _platform(index: int) -> MovingPlatform:
	return level.get_node("Platforms/MovingPlatform%s" % ("" if index == 1 else str(index)))


## top left corner of a moving platform in cells, its tiles run right from there
func _lift(index: int) -> Vector2:
	return _platform(index).get_node("base").global_position / T


## where a lift will be along its path after `ahead` px more of travel
func _ahead(index: int, ahead: float) -> float:
	return fposmod(_platform(index).get_progress() + ahead, _platform(index).curve.get_baked_length())


func _riding(index: int) -> bool:
	return player().is_on_floor() and absf(cell().y - _lift(index).y) < 0.3 and absf(cell().x - _lift(index).x - 1.0) < 2.0


## a running jump off the step catches lift one on its way left, unless lift two would pass low on the left
## while the jump off lift one is in the air
func _onto_lift_one() -> bool:
	await stand_at(278.9)
	var coming := func() -> bool: return _lift(1).y > -70.6 and absf(_lift(1).x - LIFT_ONE_GO) < 0.3 \
			and absf(_ahead(2, LIFT_ONE_JUMP - _platform(1).get_progress()) - 620.0) > 60.0
	if not await until(coming, 1800):
		return fail("lift one never came round")
	hold(-1)
	await run_to(277.6)
	await jump()
	await until(func() -> bool: return player().is_on_floor(), 90)
	hold(0)
	return _riding(1) or fail("onto lift one %s" % where())


## rides on the left end, clear of lift two coming down, and jumps across to the single block
func _lift_one_to_the_block() -> bool:
	for i in 600:
		hold(-1 if cell().x - _lift(1).x > 0.8 else 0)
		await step()
		if interrupted() or cell().y > _lift(1).y + 0.5:
			return fail("rode off lift one %s" % where())
		if _lift(1).x < 257.5 and _lift(1).y < LIFT_ONE_OFF:
			break
	hold(1)
	await run_to(_lift(1).x + 2.6, 1, 30)
	await jump()
	return await _steer_down(266.5, -78.0, 265.5, 267.5) or fail("onto the block from lift one %s" % where())


## lift two sweeps over the pair of blocks on its low run, a jump straight up meets it from below unless lift one
## would come down its right side onto the rider, an unlucky drop through the lifts' runs is hopped off over the blocks
func _onto_lift_two() -> bool:
	for i in 3:
		if not _riding(1) and not (_riding(2) and _lift(2).y < -86.0):
			break
		await until(func() -> bool: return cell().x > 269.7 or not _riding(1), 300)
		await jump()
		await until(func() -> bool: return player().is_on_floor(), 120)
	if _riding(2):
		return true
	if landed_on(-78.0, 265.5, 267.5):
		await until(func() -> bool: return _lift(2).x > 271.0, 600)
		await _leap(BLOCK_TO_PAIR)
	if not landed_on(-80.0, 268.6, 271.4):
		return fail("onto the pair of blocks %s" % where())
	await stand_at(269.5)
	var coming := func() -> bool: return absf(_lift(2).y + 84.0) < 0.6 and absf(_lift(2).x - LIFT_TWO_GO) < 0.3 \
			and absf(_ahead(1, 193.0) - 900.0) > 80.0
	if not await until(coming, 1200):
		return fail("lift two never came round")
	press("move_up")
	for i in 90:
		if cell().y < _lift(2).y - 0.1:
			steer(_lift(2).x + 1.0)
		await step()
		release_jump_after_the_peak()
		if interrupted() or (i > 3 and player().is_on_floor()):
			break
	hold(0)
	return _riding(2) or fail("onto lift two %s" % where())


## lift two climbs the right wall and heads left just under the ledge, the hop off has to come before it
func _lift_two_to_the_ledge() -> bool:
	for i in 900:
		await step()
		if interrupted() or cell().y > _lift(2).y + 0.5:
			return fail("rode off lift two %s" % where())
		if _lift(2).y < -92.5 and cell().x < 276.2:
			break
	await jump()
	return await _steer_down(274.0, -96.0, 272.6, 275.4) or fail("onto the ledge from lift two %s" % where())


## lift four is boarded at its bottom and left at its top, the teleport floor is reached right of the portal
func _ledge_to_the_teleport() -> bool:
	await stand_at(273.6)
	if not (await until(func() -> bool: return _lift(4).y > -93.5, 720) and await hop_to(271.8) and _riding(4)):
		return fail("onto lift four %s" % where())
	if not (await until(func() -> bool: return _lift(4).y < -105.4, 720) and await hop_to(275.0) \
			and landed_on(-109.0, 273.6, 276.4)):
		return fail("onto the high ledge %s" % where())
	await stand_at(274.1)
	if not (await hop_to(269.6) and landed_on(-112.0, 268.8, 271.5)):
		return fail("onto the teleport floor %s" % where())
	await run_to(268.6, -1, 60)
	await release_inputs()
	return await until(func() -> bool: return absf(cell().y + 112.0) > 5.0, 120) or fail("the teleport never fired %s" % where())


## off lift five's top end through the doorway to the flag on the loft
func _happy_ledge_to_the_doorway() -> bool:
	if not await until_landed(-125.0, 257.0, 263.0, 120):
		return fail("onto the happy ledge %s" % where())
	await stand_at(261.8)
	if not (await until(func() -> bool: return _lift(5).x < 263.0, 600) and await hop_to(_lift(5).x + 1.5) and _riding(5)):
		return fail("onto lift five %s" % where())
	await until(func() -> bool: return _lift(5).x > 276.7, 600)
	await stand_at(278.3)
	await jump()
	await wait(3)
	hold(1)
	return await until_taken(240)
