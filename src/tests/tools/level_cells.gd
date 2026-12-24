class_name LevelCells
extends RefCounted

const TILE := 16

static var _symbols := {}


static func collect(node: Node, level: Node, parent_xform: Transform2D, grid: Dictionary, objects: Array[String]) -> void:
	var xform := parent_xform
	if node is Node2D:
		xform = parent_xform * (node as Node2D).transform

	var symbol := symbol_for(node, level)
	if symbol != "":
		var cell := anchor_cell(node, symbol, xform)
		if grid.get(cell, " ") != "#":
			grid[cell] = symbol
		if symbol != "^":
			objects.append("%s %-26s cell %-12s px %s%s" % [symbol, node.name, cell, Vector2i(xform.origin), details(node)])
		return

	if node is TileMapLayer:
		var layer := node as TileMapLayer
		for cell in layer.get_used_cells():
			var world: Vector2 = xform * layer.map_to_local(cell)
			grid[to_cell(world)] = "#"

	for child in node.get_children():
		collect(child, level, xform, grid, objects)


## the map cell of an object, for spikes the one their sprite starts from
static func anchor_cell(node: Node, symbol: String, xform: Transform2D) -> Vector2i:
	var anchor: String = LevelBuilder.ANCHORS.get(symbol, "")
	if symbol in ["K", "%"] or anchor == "area":
		return to_cell(xform.origin - Vector2(node.get("size")) * TILE / 2.0)
	if symbol == "x":
		return to_cell(xform.origin + Vector2(-TILE, TILE) / 2.0)
	# a standing object's origin is on the edge it stands on, so step along its own up
	return to_cell(xform * Vector2.UP if anchor == "bottom" or symbol == LevelBuilder.SCENE_CHAR else xform.origin)


static func symbol_for(node: Node, level: Node) -> String:
	if node == level:
		return ""
	if node is Marker2D:
		return "S"
	if node.scene_file_path == "":
		return ""
	var key := _scene_key(node.scene_file_path)
	if key.begins_with("spike") or key.begins_with("hazard"):
		return "^"
	if node.get_parent() != null and node.get_parent().name == LevelBuilder.SCENE_CONTAINER:
		return LevelBuilder.SCENE_CHAR
	var symbols := _scene_symbols()
	if symbols.has(key):
		return symbols[key]
	if node is CharacterBody2D:
		return "E"
	return ""


static func _scene_symbols() -> Dictionary:
	if _symbols.is_empty():
		for ch: String in LevelBuilder.KINDS:
			_symbols[_scene_key(LevelBuilder.KINDS[ch][0])] = ch
		for preset: Array in LevelBuilder.HOUND_PRESETS.values():
			_symbols[_scene_key(preset[0])] = "D"
		_symbols[_scene_key(LevelBuilder.DONE_SCENE)] = "F"
	return _symbols


static func _scene_key(path: String) -> String:
	return path.get_file().get_basename().to_lower()


static func details(node: Node) -> String:
	var parts: PackedStringArray = []
	for property in ["segment_count", "platform_length", "x_scale", "one_time_use_chance", "can_stop_lurking",
			"should_wander", "loop", "destruction_time", "launch_speed", "pack", "patrol_distance", "lethal",
			"size", "mode", "channel", "length", "phase", "speed", "start_height", "stop_height"]:
		if property in node:
			parts.append("%s=%s" % [property, node.get(property)])
	return "" if parts.is_empty() else "  " + " ".join(parts)


static func to_cell(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))
