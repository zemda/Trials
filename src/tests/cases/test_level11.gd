extends "res://tests/routes/level11_route.gd"
## Level 11 "Rime": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const EXIT_CELL := Vector2(330.5, -3)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(18.5, 30), Vector2(110.5, 44), Vector2(146.5, -16), Vector2(260.5, -8), Vector2(293.5, -8)]
const PLATE_START := Vector2(776, 652)
const CHASM_START := Vector2(1272, 652)
const SECOND_STEP_START := Vector2(2792, -276)
const BOUNCE_START := Vector2(3096, -276)
const ICEFALL_START := Vector2(3368, -308)
const CRACKED_BLOCKS := 88


func _band(results: Array[bool], index: int) -> int:
	if index < 0 or not results[index]:
		return 0
	var low := index
	while low > 0 and results[low - 1]:
		low -= 1
	var high := index
	while high < results.size() - 1 and results[high + 1]:
		high += 1
	return high - low + 1


func _count(matches: Callable) -> int:
	var found := 0
	var pending: Array[Node] = [level]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if matches.call(node):
			found += 1
		pending.append_array(node.get_children())
	return found


## respawns at a checkpoint and, for a room in the middle of a leg, stands where the dropped flag was
func _start_at(leg_index: int, flag := Vector2.ZERO) -> void:
	await respawn_at(leg_index)
	if flag != Vector2.ZERO:
		player().teleport(flag)
		await until(func() -> bool: return player().is_on_floor(), 60)


func _sweep(play: Callable, values: Array, leg_index: int, flag := Vector2.ZERO) -> Array[bool]:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await _start_at(leg_index, flag)
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0)
		await release_inputs()
	return results


func _values(first: float, step: float, count: int) -> Array:
	var values: Array = []
	for i in count:
		values.append(first + step * i)
	return values


func _slack(name: String, results: Array[bool], index: int, step: float, unit: String) -> float:
	var band := _band(results, index) * step
	metric("%s_slack_%s" % [name, unit], snappedf(band, 0.01))
	return band


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_every_leg_alone() -> void:
	for index in leg_count():
		await check_leg_alone(index)


func test_margin_bridge_column() -> void:
	var values := _values(33.0, 0.25, 17)
	var results := await _sweep(play_bridge, values, 1)
	check(_slack("bridge", results, 8, 0.25 * 16.0, "px") >= 8.0, "the safe column takes a slam anywhere in a window of %d of %d positions" % [_band(results, 8), values.size()])


func test_margin_island_slam() -> void:
	var values := _values(87.0, 0.25, 14)
	var results := await _sweep(play_chasm, values, 1, CHASM_START)
	check(_slack("island", results, 8, 0.25 * 16.0, "px") >= 8.0, "the plate takes the slam from a window of %d of %d positions" % [_band(results, 8), values.size()])


func test_margin_spring_slam() -> void:
	var values := _values(-0.8, 0.1, 14)
	var results := await _sweep(play_first_launch, values, 2)
	check(_slack("spring", results, 6, 0.1 * 16.0, "px") >= 4.0, "the spring takes the slam from a window of %d of %d positions" % [_band(results, 6), values.size()])


func test_margin_step_slam() -> void:
	for pit in 2:
		var values := _values(160.8, 0.25, 14)
		var results := await _sweep(func(slam_x: float) -> bool: return await play_step(slam_x, pit), values, 3, SECOND_STEP_START if pit == 1 else Vector2.ZERO)
		check(_slack("step_%d" % pit, results, 6, 0.25 * 16.0, "px") >= 8.0, "the ram in pit %d is stunned from a window of %d of %d positions" % [pit + 1, _band(results, 6), values.size()])


func test_margin_bounce() -> void:
	var values := _values(199.9, 0.2, 10)
	var results := await _sweep(play_bounce, values, 3, BOUNCE_START)
	check(_slack("bounce", results, 4, 0.2 * 16.0, "px") >= 4.0, "the bounce reaches the ledge from a window of %d of %d positions" % [_band(results, 4), values.size()])


func test_margin_icefall() -> void:
	var values := _values(0.0, 4.0, 16)
	var results := await _sweep(play_icefall, values, 3, ICEFALL_START)
	check(_slack("icefall", results, 0, 4.0, "ticks") >= 4.0, "the icicle over the hole waits for a player who is up to %d ticks slow" % (_band(results, 0) * 4))


func test_margin_echo_door() -> void:
	await begin()
	await respawn_at(4)
	check(await play_echo(), "the echo leg is played: %s" % failure)
	metric("door_margin_ticks", door_margin)
	check(door_margin >= 8, "the door stays open %d ticks after the player is through" % door_margin)


func test_margin_crusher_floors() -> void:
	for last in [1, 3]:
		var values := _values(0.0, 3.0, 10)
		var results := await _sweep(func(late: int) -> bool: return await play_floors(last, late), values, 5)
		var slack := _slack("crusher_%d" % last, results, 0, 3.0, "ticks")
		check(slack >= 4.0 and slack <= 10.0, "the crusher over floor %d lets a hounded player in %d ticks late" % [last + 1, roundi(slack)])


func test_structure() -> void:
	await begin()
	check(level is LevelManager and level.level_name == "Level 11", "the scene's root is Level 11")
	check(level.abilities == 0, "the player starts without an ability")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		var flag := checkpoint_at(cell_at)
		check(flag.global_position.distance_to(cell_at * T) < 24.0 and (flag.global_position + flag.pole_base_offset()).distance_to(cell_at * T) < 12.0, "a checkpoint stands at %s" % cell_at)
	var shrines := all_of("AbilityShrine")
	check(shrines.size() == 1 and shrines[0].ability == AbilityCatalog.flag(PlayerAbilities.SLAM), "one shrine gives the slam")
	var kinds := {
		"cracked blocks": func(n: Node) -> bool: return n is CrackedBlock,
		"heavy plates": func(n: Node) -> bool: return n is SwitchPlate and n.heavy,
		"springs": func(n: Node) -> bool: return n is Spring,
		"lethal rams": func(n: Node) -> bool: return n is Ram and n.lethal,
		"stalactites": func(n: Node) -> bool: return n is Stalactite,
		"cycling crushers": func(n: Node) -> bool: return n is Crusher and n.mode == Crusher.Mode.CYCLE,
		"echo shrines": func(n: Node) -> bool: return n is EchoShrine,
		"hounds": func(n: Node) -> bool: return n is Hound,
	}
	for kind in kinds:
		check(_count(kinds[kind]) > 0, "the level has %s" % kind)
	check(_count(func(n: Node) -> bool: return n is CrackedBlock) == CRACKED_BLOCKS, "the level has %d cracked blocks" % CRACKED_BLOCKS)
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("ice_cavern") and level.get_node_or_null("Depth") != null, "the ice cavern is dressed with the cave depth")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)


func test_objects_come_back_after_a_death() -> void:
	await begin()
	await respawn_at(1)
	var blocks := _count(func(n: Node) -> bool: return n is CrackedBlock)
	check(await play_bridge(), "the bridge is broken: %s" % failure)
	check(_count(func(n: Node) -> bool: return n is CrackedBlock) < blocks, "the cracked layers are gone")
	player().die()
	await wait_for_the_respawn()
	check(_count(func(n: Node) -> bool: return n is CrackedBlock) == blocks, "the cracked layers are back after the death")
	await begin()
	await _start_at(1, PLATE_START)
	var plate := nearest("SwitchPlate", Vector2(59.5, 44)) as SwitchPlate
	check(await play_plate() and plate.is_on(), "the plate is pressed: %s" % failure)
	player().die()
	await wait_for_the_respawn()
	check(not plate.is_on(), "the plate is up again after the death")


func test_the_ram_pit_does_not_strand() -> void:
	await begin()
	await respawn_at(3)
	hold(1)
	await until(func() -> bool: return cell().x >= 162.3, 90)
	hold(0)
	await wait(ticks(4.0))
	check(deaths > 0, "a player who drops into the ram's pit without stunning it dies instead of staying stuck")


func test_the_landing_lets_a_hound_out() -> void:
	await begin()
	await respawn_at(5)
	var gate := nearest("SwitchBarrier", Vector2(312.5, -3)) as SwitchBarrier
	check(gate._len > 0, "the hound's gate is shut while nobody has landed on its plates")
	check(await play_floor(0), "the first floor is broken: %s" % failure)
	await until(func() -> bool: return gate._len == 0, 90)
	check(gate._len == 0, "the plates under the first slot open the hound's gate")
