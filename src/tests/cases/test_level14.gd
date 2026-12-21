extends "res://tests/routes/level14_route.gd"
## Level 14 "Blackwater": each leg alone from its checkpoint, the windows around the lanterns, and the whole run.

const EXIT_CELL := Vector2(1292.5, 41.5)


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


func _margin(play: Callable, values: Array, leg_index: int, metric_name: String, at := 0) -> int:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await respawn_at(leg_index)
		_leg = leg_index
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0)
		await release_inputs()
	var band := _band(results, at)
	metric(metric_name, band)
	return band


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_causeway() -> void:
	await check_leg_alone(0)


func test_bait_and_bridge() -> void:
	await check_leg_alone(1)


func test_the_long_bridge() -> void:
	await check_leg_alone(2)


func test_planks() -> void:
	await check_leg_alone(3)


func test_reeds() -> void:
	await check_leg_alone(4)


func test_lights_one() -> void:
	await check_leg_alone(5)


func test_lights_two() -> void:
	await check_leg_alone(6)


func test_lights_three() -> void:
	await check_leg_alone(7)


func test_the_drowned_hall() -> void:
	await check_leg_alone(8)


func test_the_tower() -> void:
	await check_leg_alone(9)


func test_the_long_glide() -> void:
	await check_leg_alone(10)


func test_the_burrow() -> void:
	await check_leg_alone(11)


func test_the_nest() -> void:
	await check_leg_alone(12)


func test_the_gallows() -> void:
	await check_leg_alone(13)


func test_margin_causeway_shot() -> void:
	var band := await _margin(play_causeway, range(0, 121, 10), 0, "shot_band_steps")
	check(band >= 3, "the hook may leave %d steps of 10 ticks after the swarm stirs" % band)


func test_margin_dash() -> void:
	var band := await _margin(func(delay: int) -> bool:
		player().global_position = Vector2(67.5, FLOOR) * T
		return await play_dash_and_glide(delay), range(0, 31, 2), 0, "dash_band_steps")
	check(band >= 3, "the dash may come at any of %d steps of 2 ticks in a row" % band)


func test_margin_bridge_crossing() -> void:
	var band := await _margin(play_bait_and_bridge, range(0, 161, 20), 1, "bridge_band_steps")
	check(band >= 3, "the run over the bridge may start %d steps of 20 ticks after the light" % band)


func test_margin_long_bridge() -> void:
	var band := await _margin(func(delay: int) -> bool: return await play_follow() and await play_long_bridge(delay), range(0, 61, 6), 2, "long_bridge_band_steps")
	check(band >= 3, "the second light may be shot %d steps of 6 ticks late" % band)


func test_margin_bait_off_the_bridge() -> void:
	var band := await _margin(play_bait_off_the_bridge, range(0, 721, 45), 7, "bait_band_steps")
	check(band >= 3, "the last bridge may be crossed %d steps of 45 ticks after the swarm leaves it" % band)


func test_margin_hall() -> void:
	var band := await _margin(play_hall, range(0, 1081, 60), 8, "hall_band_steps")
	check(band >= 3, "the hall may be crossed %d steps of 60 ticks after the swarms gather" % band)


func test_margin_tower() -> void:
	var band := await _margin(play_tower, range(0, 121, 10), 9, "tower_band_steps")
	check(band >= 3, "each wall lantern may be hooked %d steps of 10 ticks late" % band)


func test_margin_long_glide() -> void:
	var band := await _margin(play_long_glide, range(-40, 41, 4), 10, "glide_band_steps", 10)
	check(band >= 3, "the glide may start from %d take-off points 0.4 cells apart" % band)


func test_margin_burrow() -> void:
	var band := await _margin(play_burrow, range(0, 481, 30), 11, "burrow_band_steps")
	check(band >= 3, "the lantern bridge in the burrow holds for %d steps of 30 ticks" % band)


func test_margin_nest() -> void:
	var band := await _margin(play_nest, range(0, 1081, 60), 12, "nest_band_steps")
	check(band >= 3, "the walk under the nest may start %d steps of 60 ticks after the swarms gather" % band)


func test_margin_gallows() -> void:
	var band := await _margin(func(offset: int) -> bool: return await play_gallows(offset, 2), range(-10, 11, 5), 13, "gallows_band_steps", 2)
	check(band >= 3, "the short gap may be jumped at %d release angles 5 degrees apart" % band)


func test_the_swarm_hunts_a_player_who_waits() -> void:
	await begin()
	await respawn_at(0)
	await run_to(SWARM_SIGHT_X)
	await stop(ticks(8.0))
	check(deaths > 0, "the swarm reaches a player who stands in its sight")


func test_the_bridge_needs_its_light() -> void:
	await begin()
	await respawn_at(1)
	await run_to(191.0, 1)
	hold(1)
	await until(func() -> bool: return deaths > 0 or cell().x > 218.0, 240)
	check(deaths > 0, "the unlit bridge does not carry the player")


func test_the_tide_catches_a_player_who_waits() -> void:
	await begin()
	await respawn_at(4)
	await climb_the_chimney()
	await stop(ticks(16.0))
	check(deaths > 0, "the tide drowns a player who waits on the reeds")


func test_the_near_light_brings_the_bridge_swarm() -> void:
	await begin()
	await respawn_at(7)
	await stand_at(534.4)
	await stop(ticks(6.0))
	check(deaths > 0, "lighting the bridge lantern first brings the parked swarm down on the player")


func test_the_nest_walk_drops_a_player_who_lingers() -> void:
	await begin()
	await respawn_at(12)
	await play_nest()
	await stop(ticks(10.0))
	check(deaths > 0, "the lumen walk goes dark under a player who lingers past the last lantern")


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 14", "the level is named Level 14")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	check(all_of("MothSwarm").size() == 21, "21 swarms hunt the mire")
	check(all_of("Lantern").size() == 30, "30 lanterns light it")
	check(all_of("Rope").size() == 8, "eight ropes hang in it")
	for checkpoint in checkpoints():
		var flags := checkpoint.find_children("*", "CheckpointFlag", true, false)
		check(flags.size() == 1 and (flags[0] as CanvasItem).material == null and flags[0].find_children("*", "CheckpointKitArt", false, false).size() == 1,
				"the checkpoint at %s is the kit's rusted lantern" % (checkpoint.global_position / T))
	var abilities := player().abilities
	check(abilities.has(PlayerAbilities.DASH) and abilities.has(PlayerAbilities.GLIDE) and abilities.has(PlayerAbilities.SLAM), "the player starts with dash, glide and slam")
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("blackwater"), "the blackwater scenery")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)
