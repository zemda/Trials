extends Node
## Prints an ASCII map of a level scene: tiles and the objects placed on them.
## The scene is instantiated but never added to the tree, so no gameplay code runs.
##
##   tools/godot.sh --headless res://tests/tools/dump_level.tscn -- res://levels/level01/Level01.tscn
##
## Legend: # solid tile, ^ spikes/hazard, S player start, C checkpoint, F level end,
## T teleport, R rope, c chain, w seesaw, H hook point, d destructible platform,
## m moving platform, L lurker, A assassin, P spitter, E other enemy.

const TILE := 16

const SYMBOLS := {
	"checkpoint": "C", "leveldonearea": "F", "teleportarea": "T",
	"rope": "R", "chain": "c", "seesaw": "w", "hookpoint": "H", "destructibleplatform": "d",
	"movingplatform": "m", "lurker": "L", "assassin": "A", "spitter": "P",
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: res://tests/tools/dump_level.tscn -- <level scene path>")
		get_tree().quit(1)
		return

	var packed: PackedScene = load(args[0])
	if packed == null:
		print("cannot load ", args[0])
		get_tree().quit(1)
		return

	var level := packed.instantiate()
	var grid := {}
	var objects: Array[String] = []
	_collect(level, level, Transform2D.IDENTITY, grid, objects)

	if grid.is_empty():
		print("no tiles or objects found")
		get_tree().quit(1)
		return

	var bounds := Rect2i(grid.keys()[0], Vector2i.ONE)
	for cell: Vector2i in grid:
		bounds = bounds.expand(cell)

	print("level: ", args[0])
	print("cells x ", bounds.position.x, "..", bounds.end.x, "  y ", bounds.position.y, "..", bounds.end.y,
			"  (1 cell = ", TILE, " px)")
	for y in range(bounds.position.y, bounds.end.y + 1):
		var line := ""
		for x in range(bounds.position.x, bounds.end.x + 1):
			line += grid.get(Vector2i(x, y), " ")
		print("%5d |%s" % [y, line.rstrip(" ")])
	print("")
	for entry in objects:
		print(entry)

	level.free()
	get_tree().quit(0)


func _collect(node: Node, level: Node, parent_xform: Transform2D, grid: Dictionary, objects: Array[String]) -> void:
	var xform := parent_xform
	if node is Node2D:
		xform = parent_xform * (node as Node2D).transform

	var symbol := _symbol_for(node, level)
	if symbol != "":
		var cell := _to_cell(xform.origin)
		if grid.get(cell, " ") != "#":
			grid[cell] = symbol
		if symbol != "^":
			objects.append("%s %-26s cell %-12s px %s%s" % [symbol, node.name, cell, Vector2i(xform.origin), _details(node)])
		return # do not descend into gameplay objects

	if node is TileMapLayer:
		var layer := node as TileMapLayer
		for cell in layer.get_used_cells():
			var world: Vector2 = xform * layer.map_to_local(cell)
			grid[_to_cell(world)] = "#"

	for child in node.get_children():
		_collect(child, level, xform, grid, objects)


func _symbol_for(node: Node, level: Node) -> String:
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


func _details(node: Node) -> String:
	var parts: PackedStringArray = []
	for property in ["segment_count", "platform_length", "x_scale", "is_one_time_use", "can_stop_lurking",
			"should_wander", "loop", "destruction_time"]:
		if property in node:
			parts.append("%s=%s" % [property, node.get(property)])
	return "" if parts.is_empty() else "  " + " ".join(parts)


func _to_cell(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))
