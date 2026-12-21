extends "res://tests/routes/level19_route.gd"
## Level 19 "Pale Chapel": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.


const EXIT_CELL := Vector2(66.5, 286)
const SPAWN_CELL := Vector2(3.5, 9)


func _band(results: Array[bool]) -> int:
	var band := 0
	while band < results.size() and results[band]:
		band += 1
	return band


func _sweep(play: Callable, values: Array, leg_index: int) -> Array[bool]:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await respawn_at(leg_index)
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0)
		await release_inputs()
	return results


func _margin(play: Callable, values: Array, leg_index: int, metric_name: String) -> int:
	var band := _band(await _sweep(play, values, leg_index))
	metric(metric_name, band)
	return band


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_glass_nave() -> void:
	await check_leg_alone(0)


func test_bell_shaft() -> void:
	await check_leg_alone(1)


func test_ward_and_rail() -> void:
	await check_leg_alone(2)


func test_twin_tiers() -> void:
	await check_leg_alone(3)


func test_recall_pocket() -> void:
	await check_leg_alone(4)


func test_pit_and_plate() -> void:
	await check_leg_alone(5)


func test_spring_wall() -> void:
	await check_leg_alone(6)


func test_mirror_and_veil() -> void:
	await check_leg_alone(7)


func test_inverted_nave() -> void:
	await check_leg_alone(8)


func test_crypt_well() -> void:
	await check_leg_alone(9)


func test_margin_plate_hall() -> void:
	var band := await _margin(play_plate_hall, range(0, 41, 2), 5, "plate_hall_band_steps")
	check(band >= 3, "the jump over the pit may come at any of %d steps of 2 ticks in a row" % band)


func test_margin_veil_hall() -> void:
	var band := await _margin(play_veil_hall, range(0, 31, 2), 7, "veil_hall_band_steps")
	check(band >= 3, "the dash across the veil may come at any of %d steps of 2 ticks in a row" % band)


func test_margin_hook_release() -> void:
	var play := func(x: float) -> bool: return await play_ward_glide() and await play_rail(x)
	var band := await _margin(play, [3.0, 3.3, 3.6, 3.9, 4.2], 2, "hook_release_band_steps")
	check(band >= 3, "letting go of the rail works over %d steps of 0.3 tiles from the route's spot" % band)


func test_margin_spring_slam() -> void:
	var band := await _margin(play_spring_wall, range(0, 13, 2), 6, "spring_slam_band_steps")
	check(band >= 3, "the slam after the peak may come at any of %d steps of 2 ticks in a row" % band)


func test_margin_bridge_jump() -> void:
	var play := func(x: float) -> bool: return await play_tier_crusher() and await play_tier_spikes() and await play_glass_bridge(x)
	var band := await _margin(play, [8.4, 8.6, 8.8, 9.0, 9.2], 3, "bridge_jump_band_steps")
	check(band >= 3, "the jump off the bridge works from %d spots 0.2 tiles apart" % band)


func test_margin_shade_hops() -> void:
	var play := func(held: int) -> bool: return await play_saw() and await play_high_glass(held)
	var band := await _margin(play, [6, 5, 7, 4], 1, "high_glass_band_steps")
	check(band >= 3, "the hop over the balustrade takes %d hold lengths in a row" % band)


func test_margin_recall() -> void:
	var play := func(after: int) -> bool: return await play_pocket_crusher() and await play_recall_pocket(after)
	var band := await _margin(play, range(0, 37, 6), 4, "recall_band_steps")
	check(band >= 3, "the recall may come %d steps of 6 ticks after the latch" % band)


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 19", "the level is named Level 19")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINTS.size(), "the level has %d checkpoints" % CHECKPOINTS.size())
	for cell_at in CHECKPOINTS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	for id in [&"dash", &"glide", &"slam", &"recall", &"ward"]:
		check(abilities.has(id), "the player starts with %s" % id)
	check(level.get_node("Background").map_theme == ThemeFiles.named("pale_chapel"), "the pale chapel scenery")
	check(level.find_children("*", "Shade", true, false).size() == 8, "eight shade halls")
	check(level.find_children("*", "NullShroud", true, false).size() == 2, "two veils")


func test_layout() -> void:
	var layout := LevelLayout.read(level_path)
	check(not layout.overlaps_solid(Rect2(Vector2(-7.0, -28.0) + layout.spawn, Vector2(14.0, 31.0))), "the player spawns in the open")
	check(layout.exits.size() == 1, "one exit")
	for checkpoint in layout.checkpoints:
		var base: Vector2 = checkpoint.base
		check(layout.is_solid(base + Vector2(0.0, 4.0)) and not layout.is_solid(base - Vector2(0.0, 4.0)), "%s stands on a tile" % checkpoint.name)
		check(not layout.overlaps_solid(Rect2(Vector2(-7.0, -28.0) + checkpoint.origin, Vector2(14.0, 31.0))), "%s respawns in the open" % checkpoint.name)


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(5.0))
		check(deaths == 0, "standing 5 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)


func test_the_quiller_is_warded_off_or_it_knocks_you_off_the_ledge() -> void:
	await begin()
	await respawn_at(2)
	await play_ward_glide(64.0, false)
	await stand_at(16.6)
	await until(func() -> bool: return deaths > 0, 300)
	check(deaths > 0, "waiting under the veil for the rail without the ward, the bolts knock the player into the pit (%s)" % where())
	await begin()
	await respawn_at(2)
	check(await play_ward_glide() and deaths == 0, "with the ward the glide gets over: %s" % failure)
	check(all_of("Quiller").is_empty(), "and the turned bolt takes the quiller down")


func test_the_pit_needs_the_bridge() -> void:
	await begin()
	await respawn_at(3)
	for plate: Node in all_of("SwitchPlate"):
		plate.set_physics_process(false)
	await play_tier_crusher()
	await play_tier_spikes()
	await until_landed(87.0, 12.0, 16.0, 120)
	await run_to(12.3, -1)
	await jump()
	await dash(-1)
	var crossed := await until(func() -> bool: return cell().y > 92.0, 160)
	check(deaths > 0 or not crossed, "a jump and a dash from the edge do not get over the pit (%s)" % where())


func test_the_pocket_needs_the_recall() -> void:
	await begin()
	await respawn_at(4)
	await play_pocket_crusher()
	await play_recall_pocket(12, false)
	check(deaths > 0, "without the recall the floor of the pocket gives way under the player (%s)" % where())

