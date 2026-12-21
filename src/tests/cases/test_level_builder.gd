extends TrialsTest

const SAMPLE_TEXT := "res://tests/fixtures/builder_sample.txt"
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


func test_sample_builds_the_node_layout_of_a_real_level() -> void:
	var level := _built_sample()
	for node_name in ["Timer", "Background", "DebugUi", "PlayerStartPoint", "Pathfinder", "LevelDoneArea", "Map/base",
			"HookPoints", "SeeSaws", "SolidChains", "NotsolidChains", "Ropes", "Enemies", "Spikes", "Checkpoints",
			"Teleports", "Platforms", "Blocks", "Springs"]:
		check(level.has_node(node_name), "level has node " + node_name)
	check(level is LevelManager, "root uses a LevelManager script")
	check(level.is_in_group("gameplay_level"), "root is in gameplay_level")
	check(level.level_name == "Builder Sample", "level name is read from the description")
	check(is_equal_approx(level.respawn_height, 100.0), "respawn_height comes from the header")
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
