extends "res://tests/routes/level14_route.gd"
## Level 14 "Blackwater": each leg alone from its checkpoint, the windows around the lanterns, and the whole run.

const EXIT_CELL := Vector2(350.5, 5.5)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(88.5, 20.75), Vector2(140.5, 20.75), Vector2(194.5, 20.75), Vector2(224.5, 8.75), Vector2(266.5, 8.75), Vector2(298.5, 8.75)]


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


func _margin(play: Callable, values: Array, leg_index: int, metric_name: String) -> int:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await respawn_at(leg_index)
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0)
		await release_inputs()
	var band := _band(results, 0)
	metric(metric_name, band)
	return band


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_causeway() -> void:
	await check_leg_alone(0)


func test_bait_and_bridge() -> void:
	await check_leg_alone(1)


func test_planks() -> void:
	await check_leg_alone(2)


func test_reeds() -> void:
	await check_leg_alone(3)


func test_lights_one() -> void:
	await check_leg_alone(4)


func test_lights_two() -> void:
	await check_leg_alone(5)


func test_lights_three() -> void:
	await check_leg_alone(6)


func test_margin_causeway_shot() -> void:
	var band := await _margin(play_causeway, range(0, 121, 10), 0, "shot_band_steps")
	check(band >= 3, "the hook may leave %d steps of 10 ticks after the swarm stirs" % band)


func test_margin_dash() -> void:
	var band := await _margin(func(delay: int) -> bool:
		player().global_position = Vector2(66.5, 22.0) * T
		return await play_dash_and_glide(delay), range(0, 31, 2), 0, "dash_band_steps")
	check(band >= 3, "the dash may come at any of %d steps of 2 ticks in a row" % band)


func test_margin_bridge_crossing() -> void:
	var band := await _margin(play_bait_and_bridge, range(0, 161, 20), 1, "bridge_band_steps")
	check(band >= 3, "the run over the bridge may start %d steps of 20 ticks after the light" % band)


func test_margin_relay() -> void:
	var band := await _margin(func(delay: int) -> bool: return await play_lights(269.6, 282.5, 295.0, delay), range(0, 121, 15), 5, "relay_band_steps")
	check(band >= 3, "the run over the second bridge may start %d steps of 15 ticks after the light" % band)


func test_the_swarm_hunts_a_player_who_waits() -> void:
	await begin()
	await respawn_at(0)
	await run_to(SWARM_SIGHT_X)
	await stop(ticks(8.0))
	check(deaths > 0, "the swarm reaches a player who stands in its sight")


func test_the_bridge_needs_its_light() -> void:
	await begin()
	await respawn_at(1)
	await run_to(91.0, 1)
	hold(1)
	await until(func() -> bool: return deaths > 0 or cell().x > 118.0, 240)
	check(deaths > 0, "the unlit bridge does not carry the player")


func test_the_tide_catches_a_player_who_waits() -> void:
	await begin()
	await respawn_at(3)
	await play_reeds(2)
	await stop(ticks(16.0))
	check(deaths > 0, "the tide drowns a player who waits on the reeds")


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 14", "the level is named Level 14")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	check(all_of("MothSwarm").size() == 5, "five swarms hunt the mire")
	check(all_of("Lantern").size() == 8, "eight lanterns light it")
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
