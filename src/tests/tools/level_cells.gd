class_name LevelCells
extends RefCounted
## Reads a level scene back into a grid of ASCII symbols, one per 16 px cell.
## Shared by the dump tool and the level-builder tests so both agree on what a cell holds.

const TILE := 16

const SYMBOLS := {
	"checkpoint": "C", "leveldonearea": "F", "teleportarea": "T",
	"wisp": "W", "rope": "R", "chain": "c", "seesaw": "w", "hookpoint": "H", "destructibleplatform": "d",
	"movingplatform": "m", "lurker": "L", "assassin": "A", "spitter": "P",
}


static func collect(node: Node, level: Node, parent_xform: Transform2D, grid: Dictionary, objects: Array[String]) -> void:
	var xform := parent_xform
	if node is Node2D:
		xform = parent_xform * (node as Node2D).transform

	var symbol := symbol_for(node, level)
	if symbol != "":
		var cell := to_cell(xform.origin)
		if grid.get(cell, " ") != "#":
			grid[cell] = symbol
		if symbol != "^":
			objects.append("%s %-26s cell %-12s px %s%s" % [symbol, node.name, cell, Vector2i(xform.origin), details(node)])
		return # do not descend into gameplay objects

	if node is TileMapLayer:
		var layer := node as TileMapLayer
		for cell in layer.get_used_cells():
			var world: Vector2 = xform * layer.map_to_local(cell)
			grid[to_cell(world)] = "#"

	for child in node.get_children():
		collect(child, level, xform, grid, objects)


static func symbol_for(node: Node, level: Node) -> String:
	if node == level:
		return ""
	if node is Marker2D:
		return "S"
	if node.scene_file_path == "":
		return ""
	var key := node.scene_file_path.get_file().get_basename().to_lower()
	if key.begins_with("spike") or key.begins_with("hazard"):
		return "^"
	if SYMBOLS.has(key):
		return SYMBOLS[key]
	if node is CharacterBody2D:
		return "E"
	return ""


static func details(node: Node) -> String:
	var parts: PackedStringArray = []
	for property in ["segment_count", "platform_length", "x_scale", "is_one_time_use", "can_stop_lurking",
			"should_wander", "loop", "destruction_time"]:
		if property in node:
			parts.append("%s=%s" % [property, node.get(property)])
	return "" if parts.is_empty() else "  " + " ".join(parts)


static func to_cell(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))
