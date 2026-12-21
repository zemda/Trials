extends "res://tests/routes/level14_route.gd"
## Level 14 "Blackwater": each leg alone from its checkpoint, the windows around the lanterns, and the whole run.

const EXIT_CELL := Vector2(1066.5, 44.5)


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


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 14", "the level is named Level 14")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	check(abilities.has(PlayerAbilities.DASH) and abilities.has(PlayerAbilities.GLIDE) and abilities.has(PlayerAbilities.SLAM), "the player starts with dash, glide and slam")
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("blackwater"), "the blackwater scenery")
