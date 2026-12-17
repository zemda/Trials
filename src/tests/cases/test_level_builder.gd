extends TrialsTest

const SAMPLE_TEXT := "res://tests/fixtures/builder_sample.txt"
const SAMPLE_SCENE := "res://tests/fixtures/builder_sample.tscn"
const ORIGIN := Vector2i(0, -24)

var _map_rows: Array[String] = []


func _sample_text() -> String:
	return FileAccess.get_file_as_string(SAMPLE_TEXT)


func _read_rows() -> void:
	_map_rows.clear()
	var in_map := false
	for line in _sample_text().split("\n"):
		if line.strip_edges() == "objects:":
			break
		if in_map:
			_map_rows.append(line)
		elif line.strip_edges() == "map:":
			in_map = true


func _char_at(cell: Vector2i) -> String:
	var local := cell - ORIGIN
	if local.y < 0 or local.y >= _map_rows.size() or local.x < 0 or local.x >= _map_rows[local.y].length():
		return " "
	return _map_rows[local.y][local.x]


func _cells_of(symbol: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in _map_rows.size():
		for x in _map_rows[y].length():
			if _map_rows[y][x] == symbol:
				found.append(Vector2i(x, y) + ORIGIN)
	return found


func _build(text: String) -> Dictionary:
	return LevelBuilder.build(text)


func _built_sample() -> Node:
	var result := _build(_sample_text())
	check(result.errors.is_empty(), "the sample builds without errors: %s" % ", ".join(result.errors))
	return (result.scene as PackedScene).instantiate()


func _node_cell(node: Node2D) -> Vector2i:
	return Vector2i((node.global_position / LevelBuilder.TILE).floor())


func test_sample_builds_the_node_layout_of_a_real_level() -> void:
	var level := _built_sample()
	for node_name in ["Timer", "Background", "DebugUi", "PlayerStartPoint", "Pathfinder", "LevelDoneArea", "Map/base",
			"HookPoints", "SeeSaws", "SolidChains", "NotsolidChains", "Ropes", "Enemies", "Spikes", "Checkpoints",
			"Teleports", "Platforms", "Blocks", "Springs"]:
		check(level.has_node(node_name), "level has node " + node_name)
	check(level is LevelManager, "root uses a LevelManager script")
	check(level.is_in_group("gameplay_level"), "root is in gameplay_level")
	check(level.next_level_path == "", "next: final leaves next_level_path empty")
	check(level.level_name == "Builder Sample", "level name is read from the description")
	check(is_equal_approx(level.respawn_height, 100.0), "respawn_height comes from the header")
	level.free()


func test_sample_player_spawns_at_s() -> void:
	_read_rows()
	var start := _cells_of("S")[0]
	var level := await load_level(SAMPLE_SCENE)
	var spawn: Vector2 = level.get_node("PlayerStartPoint").global_position
	check(Vector2i((spawn / LevelBuilder.TILE).floor()) == start, "start point sits in the S cell (%s vs %s)" % [spawn, start])
	check(absf(player().global_position.x - spawn.x) < 40.0, "the player starts at S (x %s vs %s)" % [player().global_position.x, spawn.x])
	check(player().is_on_floor(), "the player stands on the floor")


func test_sample_has_every_object_kind_with_its_parameters() -> void:
	var level := _built_sample()
	var hook: Node = level.get_node("HookPoints").get_child(0)
	check(hook.x_scale == 3, "hook run of 3 H gives x_scale 3 (got %s)" % hook.x_scale)
	check(hook.is_one_time_use == false, "hook point parameter is_one_time_use=false")

	var destructible: Node = level.get_node("Platforms").get_children().filter(func(n: Node) -> bool: return "destruction_time" in n)[0]
	check(destructible.platform_length == 3, "destructible run length is 3")
	check(is_equal_approx(destructible.destruction_time, 1.0), "destruction_time=1.0")

	var movers: Array = level.get_node("Platforms").get_children().filter(func(n: Node) -> bool: return n is Path2D)
	check(movers.size() == 2, "two moving platforms (got %d)" % movers.size())
	var looping: Path2D = movers.filter(func(n: Path2D) -> bool: return n.loop)[0]
	var straight: Path2D = movers.filter(func(n: Path2D) -> bool: return not n.loop)[0]
	check(is_equal_approx(straight.loop_speed, 0.5) and is_equal_approx(straight.not_loop_speed, 0.5), "straight platform speeds")
	check(straight.curve.point_count == 2, "straight path has start and one waypoint")
	check(straight.curve.get_point_position(1).is_equal_approx(Vector2(15 * 16, 0)), "straight path ends 15 cells right of the start")
	check(looping.loop and is_equal_approx(looping.loop_speed, 3.0), "looping platform parameters")
	check(looping.curve.point_count == 5, "looping path of 3 waypoints is closed (%d points)" % looping.curve.point_count)
	check(looping.curve.get_point_position(4).is_zero_approx(), "looping path returns to the start")

	var ropes := level.get_node("Ropes").get_children()
	check(ropes.size() == 1 and ropes[0].segment_count == 10, "rope with segment_count=10")
	var chains := level.get_node("SolidChains").get_children()
	check(chains.size() == 1 and chains[0].segment_count == 8, "solid chain with segment_count=8 in SolidChains")
	var loose_chains := level.get_node("NotsolidChains").get_children()
	check(loose_chains.size() == 1, "one non-solid chain")
	check(level.get_node("SeeSaws").get_child_count() == 1 and level.get_node("SeeSaws").get_child(0).segment_count == 7, "seesaw with segment_count=7")

	check(level.get_node("Checkpoints").get_child_count() == 1, "one checkpoint")
	var spitter: Node = level.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Spitter"))[0]
	check(is_equal_approx(spitter._shoot_cooldown, 2.5), "spitter _shoot_cooldown=2.5")
	var enemy_names: Array = level.get_node("Enemies").get_children().map(func(n: Node) -> String: return n.name)
	for expected in ["Lurker", "Assassin", "Spitter", "Wisp"]:
		check(enemy_names.any(func(n: String) -> bool: return n.begins_with(expected)), "enemy %s present" % expected)
	check(level.get_node("Spikes").get_child_count() == 4, "four spike runs become four spikes nodes (got %d)" % level.get_node("Spikes").get_child_count())

	var teleport: Node = level.get_node("Teleports").get_child(0)
	check(is_equal_approx(teleport.correct_chance, 0.4) and is_equal_approx(teleport.fade_time, 3.0), "teleport parameters")
	_read_rows()
	var one := _cells_of("1")[0]
	var two := _cells_of("2")[0]
	var happy: Vector2 = teleport.position + teleport.get_node("HappyPath").position
	var sad: Vector2 = teleport.position + teleport.get_node("SadPath").position
	check(happy.is_equal_approx((Vector2(one) + Vector2(0.5, 0.5)) * 16.0), "HappyPath marks destination 1 (%s)" % happy)
	check(sad.is_equal_approx((Vector2(two) + Vector2(0.5, 0.5)) * 16.0), "SadPath marks destination 2 (%s)" % sad)
	check(level.get_node("LevelDoneArea").get_parent() == level, "LevelDoneArea is a direct child of the root")
	check(level.get_node("LevelDoneArea").is_final_level, "next: final marks the exit as final like Level04")
	check_near(level.get_node("LevelDoneArea").scale_factor, 0.3, 0.001, "exit scale_factor matches levels 2-4")
	level.free()


func test_sample_has_a_spring_and_cracked_blocks() -> void:
	var level := _built_sample()
	var springs := level.get_node("Springs").get_children()
	check(springs.size() == 1 and is_equal_approx(springs[0].launch_speed, 700.0), "one spring with launch_speed=700")
	_read_rows()
	var cell := _cells_of("J")[0]
	check_near(springs[0].position.y, (cell.y + 1) * 16.0, 0.01, "spring base sits on the bottom edge of its cell")
	check_near(springs[0].position.x, cell.x * 16.0 + 8.0, 0.01, "spring base is centred in its cell")
	var blocks := level.get_node("Blocks").get_children()
	check(blocks.size() == 2, "two cracked blocks (got %d)" % blocks.size())
	check(blocks.any(func(n: Node) -> bool: return not n.breaks_from_dash), "breaks_from_dash=false applied to one block")
	level.free()


func test_sample_has_traps_a_spider_a_hound_and_the_tide() -> void:
	_read_rows()
	var level := _built_sample()
	var traps := level.get_node("Traps").get_children()
	var stalactite: Node2D = traps.filter(func(n: Node) -> bool: return n is Stalactite)[0]
	var cell := _cells_of("v")[0]
	check(stalactite.position.is_equal_approx(Vector2(cell.x * 16.0 + 8.0, cell.y * 16.0)), "stalactite hangs from the top edge centre of its cell (%s)" % stalactite.position)
	check(is_equal_approx(stalactite.trigger_depth, 100.0), "stalactite trigger_depth=100")

	var crusher: Node2D = traps.filter(func(n: Node) -> bool: return n is Crusher)[0]
	cell = _cells_of("K")[0]
	check(crusher.position.is_equal_approx(Vector2(cell * 16) + Vector2(16.0, 16.0)), "a 2x2 crusher is centred on the block whose top-left is its cell (%s)" % crusher.position)
	check(is_equal_approx(crusher.max_travel, 96.0), "crusher max_travel=96")

	var pendulum: Node2D = traps.filter(func(n: Node) -> bool: return n is Pendulum)[0]
	cell = _cells_of("O")[0]
	check(pendulum.position.is_equal_approx(Vector2(cell.x * 16.0 + 8.0, cell.y * 16.0)), "pendulum pivots at the top edge centre of its cell")
	check(is_equal_approx(pendulum.length, 48.0) and is_equal_approx(pendulum.max_angle, 45.0), "pendulum length and max_angle")

	var saw: Node2D = traps.filter(func(n: Node) -> bool: return n is RailSaw)[0]
	check(saw.points == PackedVector2Array([Vector2.ZERO, Vector2(80.0, 0.0)]), "rail saw path=55,-20 runs 5 cells right of its cell (%s)" % saw.points)
	check(is_equal_approx(saw.speed, 80.0), "rail saw speed=80")

	var enemies := level.get_node("Enemies").get_children()
	var spider: Node2D = enemies.filter(func(n: Node) -> bool: return n is Spider)[0]
	cell = _cells_of("X")[0]
	check(spider.position.is_equal_approx(Vector2(cell * 16) + Vector2(8.0, 8.0)), "spider sits at its cell centre")
	check(spider.lethal and is_equal_approx(spider.patrol_distance, 32.0), "spider lethal=true patrol_distance=32")

	var hound: Node2D = enemies.filter(func(n: Node) -> bool: return n is Hound)[0]
	cell = _cells_of("D")[0]
	check(hound.scene_file_path.ends_with("HoundRunner.tscn"), "preset=runner picks the runner (%s)" % hound.scene_file_path)
	check(hound.pack == &"alpha" and is_equal_approx(hound.wake_range, 0.0), "hound pack=alpha wake_range=0")
	check_near(hound.position.y, (cell.y + 1) * 16.0 - 7.0, 0.01, "hound stands on the bottom edge of its cell")

	var tide: Node2D = level.get_node_or_null("Tide")
	check(tide != null and tide.get_parent() == level, "the tide is a direct child of the root")
	if tide != null:
		check_near(tide.position.y, _cells_of("~")[0].y * 16.0, 0.01, "the tide's surface starts at the top edge of its cell")
		check_near(tide.start_height, -30 * 16.0, 0.01, "start_row=-30 sets start_height")
		check_near(tide.stop_height, -20 * 16.0, 0.01, "stop_row=-20 sets stop_height")
		check(is_equal_approx(tide.speed, 30.0), "tide speed=30")
	var gate: Node = level.get_node("TideGates").get_child(0)
	check(gate is TideGate and gate.mode == TideGate.Mode.PAUSE and is_equal_approx(gate.value, 2.0), "tide gate mode=1 value=2")
	level.free()


func test_level_cells_names_the_new_kinds() -> void:
	_read_rows()
	var level := _built_sample()
	var grid := {}
	var objects: Array[String] = []
	LevelCells.collect(level, level, Transform2D.IDENTITY, grid, objects)
	level.free()
	for symbol in ["v", "K", "O", "*", "X", "D", "~", "g"]:
		var cell := _cells_of(symbol)[0]
		check(grid.get(cell) == symbol, "LevelCells shows '%s' at %s (got '%s')" % [symbol, cell, grid.get(cell, " ")])


func test_tiles_match_the_map_and_are_autotiled() -> void:
	_read_rows()
	var level := _built_sample()
	var layer: TileMapLayer = level.get_node("Map/base")
	var solid_cells := {}
	for cell in layer.get_used_cells():
		solid_cells[cell + Vector2i.ZERO] = true
	for y in _map_rows.size():
		for x in _map_rows[y].length():
			var cell := Vector2i(x, y) + ORIGIN
			var is_solid := _map_rows[y][x] == "#"
			if solid_cells.has(cell) != is_solid:
				check(false, "cell %s: map says '%s', tile layer says %s" % [cell, _map_rows[y][x], solid_cells.has(cell)])
				level.free()
				return
	check(true, "every cell of the tile layer matches the map")
	var atlas_coords := {}
	for cell in layer.get_used_cells():
		atlas_coords[layer.get_cell_atlas_coords(cell)] = true
	check(atlas_coords.size() > 4, "autotiling picked several atlas tiles (%d)" % atlas_coords.size())
	level.free()


func test_level_cells_reads_the_built_level_back() -> void:
	_read_rows()
	var level := _built_sample()
	var grid := {}
	var objects: Array[String] = []
	LevelCells.collect(level, level, Transform2D.IDENTITY, grid, objects)
	level.free()
	var mismatches := 0
	for y in _map_rows.size():
		for x in _map_rows[y].length():
			var cell := Vector2i(x, y) + ORIGIN
			if (_map_rows[y][x] == "#") != (grid.get(cell, " ") == "#"):
				mismatches += 1
	check(mismatches == 0, "LevelCells finds the same solid cells as the map (%d differ)" % mismatches)
	check(grid.get(_cells_of("S")[0]) == "S", "LevelCells sees the start")
	check(grid.get(_cells_of("F")[0]) == "F", "LevelCells sees the end")
	check(grid.get(_cells_of("T")[0]) == "T", "LevelCells sees the teleport")


func test_committed_sample_is_up_to_date() -> void:
	var fresh := _built_sample()
	var committed: Node = (load(SAMPLE_SCENE) as PackedScene).instantiate()
	var same := fresh.get_child_count() == committed.get_child_count()
	for container in ["HookPoints", "SeeSaws", "SolidChains", "NotsolidChains", "Ropes", "Enemies", "Spikes", "Checkpoints", "Teleports", "Platforms", "Blocks", "Springs", "Traps", "TideGates"]:
		same = same and fresh.get_node(container).get_child_count() == committed.get_node(container).get_child_count()
	check(same, "builder_sample.tscn matches what the builder makes from builder_sample.txt (rebuild it with tests/tools/build_level.tscn)")
	var layer_a: TileMapLayer = fresh.get_node("Map/base")
	var layer_b: TileMapLayer = committed.get_node("Map/base")
	check(layer_a.get_used_cells().size() == layer_b.get_used_cells().size(), "committed tile layer matches")
	fresh.free()
	committed.free()


func test_death_respawns_and_recreates_storable_nodes() -> void:
	var level := await load_level(SAMPLE_SCENE)
	await physics_frames(30)
	var start: Vector2 = level.get_node("PlayerStartPoint").global_position
	var storable_before := get_tree().get_nodes_in_group("storable").size()
	check(storable_before > 0, "the sample has storable nodes")
	var deaths := [0]
	var count := func() -> void: deaths[0] += 1
	player().player_death.connect(count)

	player().global_position = Vector2(start.x, level.respawn_height + 100.0)
	player().velocity = Vector2.ZERO
	await physics_frames(120)

	check(deaths[0] == 1, "one death announced (got %d)" % deaths[0])
	check(not player().is_dead, "the player is alive again")
	check(absf(player().global_position.x - start.x) < 40.0 and absf(player().global_position.y - start.y) < 150.0,
			"the player is back at the start (at %s)" % player().global_position)
	check(get_tree().get_nodes_in_group("storable").size() == storable_before, "storable nodes were re-created")
	player().player_death.disconnect(count)


func test_pathfinder_routes_an_enemy_across_the_flat_floor() -> void:
	var level := await load_level(SAMPLE_SCENE)
	var manager: PathfinderManager = level.get_node("Pathfinder")
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	manager.unregister_characters()
	await physics_frames(1)
	var layer: TileMapLayer = manager.tile_map
	check(layer == level.get_node("Map/base"), "the pathfinder is wired to the built tile layer")
	var scene: PackedScene = load("res://nodes/enemy/test_for_pf/test_for_pf.tscn")
	var enemy: Enemy = scene.instantiate()
	enemy.debug_draw = false
	level.add_child(enemy)
	enemy.global_position = layer.to_global(layer.map_to_local(Vector2i(5, -2)))
	manager.register_character(enemy)
	await physics_frames(20)
	var waited := 0
	while not manager.is_ready_for(enemy) and waited < 3600:
		await get_tree().physics_frame
		waited += 1
	if not check(manager.is_ready_for(enemy), "navigation graph ready after %d frames" % waited):
		return
	var goal := layer.to_global(layer.map_to_local(Vector2i(18, -2)))
	check(enemy.fsm.current_state.move_to(goal), "the enemy finds a route along the flat floor")


func _fails(text: String, expected: String) -> void:
	var result := _build(text)
	check(result.scene == null, "build fails for: " + expected)
	var joined := " | ".join(result.errors)
	check(joined.to_lower().contains(expected.to_lower()), "error mentions '%s', got: %s" % [expected, joined])


const WRAP := "name: T\nnext: final\norigin: 0,0\nmap:\n%s\n"
const OK_ROWS := "######\n#    #\n# S F#\n######"


func test_a_minimal_description_builds() -> void:
	var result := _build(WRAP % OK_ROWS)
	check(result.errors.is_empty() and result.scene != null, "minimal level builds: %s" % ", ".join(result.errors))


func test_unknown_character_is_reported_with_its_cell() -> void:
	_fails(WRAP % "######\n#    #\n#S?F #\n######", "(2,2)")


func test_missing_start_or_finish_is_an_error() -> void:
	_fails(WRAP % "######\n#    #\n#   F#\n######", "start")
	_fails(WRAP % "######\n#    #\n#S   #\n######", "F")


func test_object_in_solid_is_an_error() -> void:
	_fails(WRAP % "######\n#C   #\n#S  F#\n######", "solid")


func test_unpaired_teleport_is_an_error() -> void:
	var text := "name: T\nnext: final\norigin: 0,0\nmap:\n#######\n#     #\n#S T F#\n#######\nobjects:\n@3,2 happy=1 sad=2\n"
	_fails(text, "partner")


func test_hazard_mistakes_are_errors() -> void:
	_fails(WRAP % "######\n#~  ~#\n#S  F#\n######", "second tide")
	_fails(WRAP % "######\n#    #\n#Sv F#\n######", "stalactite")
	_fails("name: T\nnext: final\norigin: 0,0\nmap:\n######\n#    #\n#SD F#\n######\nobjects:\n@2,2 preset=wolf\n", "preset")
	_fails("name: T\nnext: final\norigin: 0,0\nmap:\n######\n#K   #\n#S  F#\n######\nobjects:\n@1,1 size=Vector2i(2,3)\n", "overlaps")
	_fails("name: T\nnext: final\norigin: 0,0\nmap:\n######\n#*   #\n#S  F#\n######\nobjects:\n@1,1 path=0,1\n", "solid")


func test_rail_hooks_and_hook_crates_build_from_their_characters() -> void:
	var text := "name: T\nnext: final\norigin: 0,0\nmap:\n##########\n#        #\n# =      #\n#        #\n#S  x   F#\n##########\nobjects:\n@2,2 path=6,2;6,3 loop=true mode=1 speed=90 channel=lift\n"
	var result := _build(text)
	if not check(result.errors.is_empty() and result.scene != null, "rail hook and crate level builds: %s" % ", ".join(result.errors)):
		return
	var level: Node = (result.scene as PackedScene).instantiate()
	var rail: Node2D = level.get_node("HookPoints").get_child(0)
	check(rail is RailHook, "= makes a RailHook in HookPoints (%s)" % rail)
	check(rail.position == Vector2(40, 40), "the rail starts at its cell centre (%s)" % rail.position)
	check(rail.points == PackedVector2Array([Vector2.ZERO, Vector2(64, 0), Vector2(64, 16)]), "path= gives the rail's corners (%s)" % rail.points)
	check(rail.loop and rail.mode == RailHook.Mode.RIDE and is_equal_approx(rail.speed, 90.0) and rail.channel == "lift", "loop, mode, speed and channel are applied")
	var crate: Node2D = level.get_node("Crates").get_child(0)
	check(crate is HookCrate, "x makes a HookCrate in Crates (%s)" % crate)
	check(crate.position == Vector2(80, 64), "the crate's bottom-left cell is its map cell (%s)" % crate.position)
	var grid := {}
	var objects: Array[String] = []
	LevelCells.collect(level, level, Transform2D.IDENTITY, grid, objects)
	check(grid.get(Vector2i(2, 2)) == "=" and grid.get(Vector2i(4, 4)) == "x", "LevelCells reads = and x back at their cells (%s, %s)" % [grid.get(Vector2i(2, 2)), grid.get(Vector2i(4, 4))])
	level.free()
	var plain := _build(WRAP % OK_ROWS)
	var bare: Node = (plain.scene as PackedScene).instantiate()
	check(not bare.has_node("Crates"), "a level without crates gets no Crates node")
	bare.free()


func test_rail_hook_and_crate_mistakes_are_errors() -> void:
	_fails(WRAP % "######\n#   ##\n#S x#F\n######", "overlaps")
	_fails("name: T\nnext: final\norigin: 0,0\nmap:\n######\n#=   #\n#S  F#\n######\nobjects:\n@1,1 path=0,1\n", "solid")
