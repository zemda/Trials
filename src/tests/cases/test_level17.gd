extends "res://tests/routes/level17_route.gd"
## Level 17 "Cinderdeep": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const EXIT_CELL := Vector2(348.5, 37.0)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(52.5, 38.0), Vector2(98.5, 14.0), Vector2(125.5, 14.0), Vector2(147.5, 14.0), Vector2(200.5, 44.0), Vector2(222.5, 14.0), Vector2(247.5, 11.0), Vector2(312.5, 38.0)]
const STEP := 2
const PLAYER_BOX := Rect2(-7.0, -28.0, 14.0, 31.0)
const FLAG_REST := 4.0


func _margin(play: Callable, leg_index: int, baseline: int, metric_name: String) -> int:
	var values := range(maxi(0, baseline - 20), baseline + 21, STEP)
	var results := await RouteMargin.new(self).sweep(play, values, leg_index)
	var band := RouteMargin.band_of(results, values.find(baseline)) * STEP
	metric(metric_name, band)
	return band


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_ash_ledge() -> void:
	await check_leg_alone(0)


func test_staircase() -> void:
	await check_leg_alone(1)


func test_the_well() -> void:
	await check_leg_alone(2)


func test_ember_gate() -> void:
	await check_leg_alone(3)


func test_span() -> void:
	await check_leg_alone(4)


func test_chimney() -> void:
	await check_leg_alone(5)


func test_heavy_plate() -> void:
	await check_leg_alone(6)


func test_crossfire() -> void:
	await check_leg_alone(7)


func test_fire_walk() -> void:
	await check_leg_alone(8)


func test_margin_ash_ledge() -> void:
	var band := await _margin(play_first_ledge, 0, RIDE_DELAY, "ash_ledge_band_ticks")
	check(band >= 4, "the jump may come at any of %d ticks in a row after the hiss starts" % band)


func test_margin_staircase() -> void:
	var band := await _margin(play_staircase, 1, RIDE_DELAY, "staircase_band_ticks")
	check(band >= 4, "every jump of the staircase may come at any of %d ticks in a row" % band)


func test_margin_well() -> void:
	var band := await _margin(play_well, 2, WELL_LEAD, "well_band_ticks")
	check(band >= 4, "the step off the rim may come at any of %d ticks in a row" % band)


func test_margin_first_pillar() -> void:
	var band := await _margin(play_span_to_pillar, 4, RIDE_DELAY, "first_pillar_band_ticks")
	check(band >= 4, "the jump from the pillar may come at any of %d ticks in a row" % band)


func test_margin_second_pillar() -> void:
	var play := func(delay: int) -> bool: return await play_span_to_pillar() and await play_span_to_ledge(delay)
	var band := await _margin(play, 4, RIDE_DELAY, "second_pillar_band_ticks")
	check(band >= 4, "the jump over the pit may come at any of %d ticks in a row" % band)


func test_margin_chimney_low() -> void:
	var band := await _margin(play_chimney_low, 5, RIDE_DELAY, "chimney_low_band_ticks")
	check(band >= 4, "every jump of the lower chimney may come at any of %d ticks in a row" % band)


func test_margin_chimney_high() -> void:
	var play := func(delay: int) -> bool: return await play_chimney_low() and await play_chimney_high(delay)
	var band := await _margin(play, 5, RIDE_DELAY, "chimney_high_band_ticks")
	check(band >= 4, "every jump of the upper chimney may come at any of %d ticks in a row" % band)


func test_margin_heavy_plate() -> void:
	var band := await _margin(play_heavy_plate, 6, RECALL_LAG, "heavy_plate_band_ticks")
	check(band >= 4, "the recall off the plate may come at any of %d ticks in a row" % band)


func test_margin_tunnel() -> void:
	var band := await _margin(play_tunnel, 7, RIDE_DELAY, "tunnel_band_ticks")
	check(band >= 4, "the jump into the column under the tunnel may come at any of %d ticks in a row" % band)


func test_margin_fire_walk() -> void:
	var band := await _margin(play_fire_walk, 8, HOP_LEAD, "fire_walk_band_ticks")
	check(band >= 4, "every hop of the fire walk may come at any of %d ticks in a row" % band)


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 17", "the level is named Level 17")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	for id in [PlayerAbilities.DASH, PlayerAbilities.GLIDE, PlayerAbilities.SLAM, PlayerAbilities.RECALL, PlayerAbilities.WARD]:
		check(abilities.has(id), "the player starts with %s" % id)
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("cinderdeep"), "the cinderdeep scenery")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(8.0))
		check(deaths == 0, "standing 8 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)


func test_layout() -> void:
	var layout := LevelLayout.read(level_path)
	check(not layout.overlaps_solid(Rect2(PLAYER_BOX.position + layout.spawn, PLAYER_BOX.size)), "the player spawns in the open")
	check(layout.exits.size() == 1, "the level has one exit")
	for checkpoint in layout.checkpoints:
		var base: Vector2 = checkpoint.base
		check(layout.is_solid(base + Vector2(0.0, FLAG_REST)) and not layout.is_solid(base - Vector2(0.0, FLAG_REST)), "%s stands on a tile" % checkpoint.name)
		check(not layout.overlaps_solid(Rect2(PLAYER_BOX.position + checkpoint.origin, PLAYER_BOX.size)), "%s respawns in the open" % checkpoint.name)
