extends "res://tests/routes/level18_route.gd"
## Level 18 "Rift": each leg alone from its checkpoint, the margins of every room, what each room needs, and the whole run.

const EXIT_CELL := Vector2(818.5, 29.5)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(196.5, 19), Vector2(240.5, 21), Vector2(333.5, 21), Vector2(444.5, 22),
		Vector2(500.5, 49), Vector2(586.5, 49), Vector2(778.5, 47)]


func _cells(from: int, to: int, step := 1) -> Array:
	return range(from, to, step).map(func(x: int) -> float: return float(x))


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_drift() -> void:
	await check_leg_alone(0)


func test_rail() -> void:
	await check_leg_alone(1)


func test_shuttle() -> void:
	await check_leg_alone(2)


func test_crystals() -> void:
	await check_leg_alone(3)


func test_sink() -> void:
	await check_leg_alone(4)


func test_recall() -> void:
	await check_leg_alone(5)


func test_ward() -> void:
	await check_leg_alone(6)


func test_orbit() -> void:
	await check_leg_alone(7)


func test_margin_lee() -> void:
	var band := await RouteMargin.new(self).band(play_lee, RouteMargin.around(LEE_EDGE, 6), 0, LEE_EDGE, "lee_band_steps")
	check(band >= 4, "the takeoff may be any of %d quarter cells in a row" % band)


func test_margin_rail() -> void:
	var band := await RouteMargin.new(self).band(play_rail_ride, _cells(216, 232, 2), 1, RAIL_RELEASE, "rail_release_band_cells")
	check(band >= 2, "letting go may happen at any of %d even cells in a row" % band)


func test_margin_shuttle() -> void:
	var band := await RouteMargin.new(self).band(play_shuttle_ride, _cells(291, 301), 2, SHUTTLE_RELEASE, "shuttle_release_band_cells")
	check(band >= 3, "letting go of the shuttle may happen at any of %d cells in a row" % band)


func test_margin_crystals() -> void:
	var band := await RouteMargin.new(self).band(play_first_crossing, range(0, 16), 3, CRYSTAL_DELAY, "crystals_band_ticks")
	check(band >= 4, "the first dash may come at any of %d ticks in a row" % band)


func test_margin_sink() -> void:
	var band := await RouteMargin.new(self).band(play_sink, range(0, 13), 4, PLUG_DELAY, "sink_band_ticks")
	check(band >= 4, "the slam after the first plug may come at any of %d ticks in a row" % band)


func test_margin_recall() -> void:
	var played := func(delay: int) -> bool: return await play_pocket(513.4, 515.2, delay) and await walk_on_to(533.0)
	var band := await RouteMargin.new(self).band(played, range(0, 25, 2), 5, RECALL_DELAY, "recall_band_steps")
	check(band >= 2, "the recall may come at any of %d steps of 2 ticks in a row" % band)


func test_margin_ward() -> void:
	guarding = true
	var band := await RouteMargin.new(self).band(play_gallery, RouteMargin.around(GALLERY_EDGE, 4), 6, GALLERY_EDGE, "ward_band_steps")
	guarding = false
	check(band >= 4, "the takeoff toward the quiller may be any of %d quarter cells in a row" % band)


func test_margin_orbit() -> void:
	var band := await RouteMargin.new(self).band(play_orbit, RouteMargin.around(AROUND_EDGE, 4), 7, AROUND_EDGE, "orbit_band_steps")
	check(band >= 4, "the takeoff round the well may be any of %d quarter cells in a row" % band)


func test_the_crystal_is_needed() -> void:
	await begin()
	await respawn_at(3)
	var played := await play_crystals(338.5, 0, 1e6, 22.0, 368.0, 393.0)
	check(not played or deaths > 0, "a player who skips the crystal does not get across")


func test_the_sink_needs_the_slam() -> void:
	await begin()
	await respawn_at(4)
	await into_the_sink()
	await stand_at(461.5)
	await jump()
	await slam_down()
	await wait(ticks(2.0))
	check(deaths > 0, "falling through the broken plug without a slam ends in the well")


func test_the_pocket_needs_the_recall() -> void:
	await begin()
	await respawn_at(5)
	await into_the_pocket(513.4, 515.2)
	for way in [Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
		await jump()
		await dash(way.x, way.y)
		await wait(ticks(1.0))
	check(deaths > 0 or (cell().y > 51.0 and cell().x > 513.0 and cell().x < 517.0), "without a recall the sealed pocket keeps the player")


func test_the_ferry_needs_the_ward() -> void:
	await begin()
	await respawn_at(6)
	guarding = true
	await play_gallery(GALLERY_EDGE)
	guarding = false
	var played := await play_ferry(659.5, 693.0, Vector2(702.5, 56))
	check(not played or deaths > 0, "a rider who does not ward is shot off the ferry")


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 18", "the level is named Level 18")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	for ability in [PlayerAbilities.DASH, PlayerAbilities.GLIDE, PlayerAbilities.SLAM, PlayerAbilities.RECALL, PlayerAbilities.WARD]:
		check(abilities.has(ability), "the player starts with %s" % ability)
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("rift"), "the rift scenery")
	check(all_of("GravityWell").size() == 31, "thirty-one gravity wells")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)
