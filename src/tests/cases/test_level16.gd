extends "res://tests/routes/level16_route.gd"
## Level 16 "Rampart": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const PLAYER_BOX := Rect2(-7.0, -28.0, 14.0, 31.0)
const FLAG_REST := 4.0
const EXIT_CELL := Vector2(436.5, 10.5)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(61.5, 20.75), Vector2(84.5, 20.75), Vector2(128.5, 18.75), Vector2(192.5, 20.75), Vector2(234.5, 6.75), Vector2(322.5, 6.75), Vector2(386.5, 20.75)]


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_shrine() -> void:
	await check_leg_alone(0)


func test_bolt_stairs() -> void:
	await check_leg_alone(1)


func test_keys() -> void:
	await check_leg_alone(2)


func test_crossfire() -> void:
	await check_leg_alone(3)


func test_gatehouse() -> void:
	await check_leg_alone(4)


func test_wall_walk() -> void:
	await check_leg_alone(5)


func test_murder_corridor() -> void:
	await check_leg_alone(6)


func test_moat() -> void:
	await check_leg_alone(7)


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 16", "the level is named Level 16")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	check(abilities.has(PlayerAbilities.DASH) and abilities.has(PlayerAbilities.GLIDE) and abilities.has(PlayerAbilities.SLAM) and abilities.has(PlayerAbilities.RECALL), "the player starts with dash, glide, slam and recall")
	check(not abilities.has(PlayerAbilities.WARD), "the ward comes from the shrine")
	for target in all_of("SwitchTarget"):
		check(target.find_children("*", "ChainMount", true, false).size() == 1, "%s hangs from a mount" % target.name)
	var background: Node = level.get_node("Background")
	check(background.map_theme == ThemeFiles.named("rampart"), "the rampart scenery")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)


func test_layout() -> void:
	var layout := LevelLayout.read(level_path)
	check(not layout.overlaps_solid(Rect2(PLAYER_BOX.position + layout.spawn, PLAYER_BOX.size)), "the player spawns in the open")
	for checkpoint in layout.checkpoints:
		var base: Vector2 = checkpoint.base
		check(layout.is_solid(base + Vector2(0.0, FLAG_REST)) and not layout.is_solid(base - Vector2(0.0, FLAG_REST)), "%s stands on a tile" % checkpoint.name)
		check(not layout.overlaps_solid(Rect2(PLAYER_BOX.position + checkpoint.origin, PLAYER_BOX.size)), "%s respawns in the open" % checkpoint.name)
	for exit in layout.exits:
		check(not layout.is_solid(exit) and layout.bounds.has_point(exit), "the exit is in the open")
	for enemy in layout.enemies:
		var body: Rect2 = enemy.body
		check(not layout.overlaps_solid(body.grow(-1.0)) and layout.bounds.has_point(body.get_center()), "%s stands in the open" % enemy.name)


func test_margin_shrine_ward() -> void:
	var band := await RouteMargin.new(self).band(play_shrine, range(26, 99, 6), 0, roundi(WARD_RANGE), "shrine_ward_band_steps")
	check(band >= 4, "the ward may go up at any of %d distances (6 px apart) in a row" % band)


func test_margin_keys_ward() -> void:
	var band := await RouteMargin.new(self).band(play_keys, range(26, 99, 6), 2, roundi(WARD_RANGE), "keys_ward_band_steps")
	check(band >= 4, "the ward in the glide may go up at any of %d distances (6 px apart) in a row" % band)


func test_margin_bolt_stairs_top_bait() -> void:
	var band := await RouteMargin.new(self).band(play_bolt_stairs_top_bait, range(BAIT_LEAD - 5, BAIT_LEAD + 4), 1, BAIT_LEAD, "bolt_stairs_top_bait_band_ticks")
	check(band >= 3, "the jump into the aim may come at any of %d ticks in a row and the peg is still reachable" % band)


func test_margin_gatehouse_top_bait() -> void:
	var band := await RouteMargin.new(self).band(play_gatehouse_top_bait, range(BAIT_LEAD - 5, BAIT_LEAD + 4), 4, BAIT_LEAD, "gatehouse_top_bait_band_ticks")
	check(band >= 4, "the jump into the aim may come at any of %d ticks in a row and the peg is still reachable" % band)


func test_margin_wall_walk_lull() -> void:
	var band := await RouteMargin.new(self).band(func(delay: int) -> bool: return await play_wall_walk(delay, GUST_DELAY), range(LULL_DELAY - 8, 121, 8), 5, LULL_DELAY, "wall_walk_lull_band_steps")
	check(band >= 3, "the jump over the first cut may come at any of %d steps (8 ticks apart) of the lull" % band)


func test_margin_wall_walk_gust() -> void:
	var band := await RouteMargin.new(self).band(func(delay: int) -> bool: return await play_wall_walk(LULL_DELAY, delay), range(GUST_DELAY - 16, 121, 8), 5, GUST_DELAY, "wall_walk_gust_band_steps")
	check(band >= 3, "the glide over the second cut may start at any of %d steps (8 ticks apart) of the gust" % band)


func test_margin_crusher_dash() -> void:
	var band := await RouteMargin.new(self).band(play_murder_corridor, range(CRUSHER_DELAY - 12, CRUSHER_DELAY + 13, 2), 6, CRUSHER_DELAY, "crusher_dash_band_steps")
	check(band >= 2, "the dash under a pair may start at any of %d steps (2 ticks apart)" % band)


func test_margin_moat_recall() -> void:
	var band := await RouteMargin.new(self).band(play_moat, range(RECALL_DELAY - 12, RECALL_DELAY + 25, 3), 7, RECALL_DELAY, "moat_recall_band_steps")
	check(band >= 2, "the recall may come at any of %d steps (3 ticks apart) after the aim locks" % band)



func test_a_shielded_quiller_outlives_a_turned_shot() -> void:
	await begin()
	var archer := quiller_near(Vector2(66.5, 35))
	check(archer != null and archer.shielded, "the quiller in the pit is shielded")
	archer.shot_down()
	await wait(2)
	check(is_instance_valid(archer) and not archer.is_queued_for_deletion(), "a shot turned back does not bring a shielded quiller down")
