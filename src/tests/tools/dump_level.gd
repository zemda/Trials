extends Node
##   tools/godot.sh --headless res://tests/tools/dump_level.tscn -- res://levels/level01/Level01.tscn
## Legend: # solid tile, ^ spikes/hazard, S player start, C checkpoint, F level end,
## T teleport, R rope, c chain, w seesaw, H hook point, d destructible platform,
## m moving platform, L lurker, A assassin, P spitter, W wisp, B cracked block, J spring,
## v stalactite, K crusher (top-left cell), O pendulum, * rail saw, X spider, D hound, ~ tide, g tide gate, % wind zone (top-left cell),
## p plate, t target, G gate, b bridge, M ram,
## E echo shrine or another enemy, e echo ward, = rail hook, x hook crate (bottom-left cell), @ placed by scene=.
## The other characters are the map characters of level_builder.gd.

const TILE := LevelCells.TILE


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
	LevelCells.collect(level, level, Transform2D.IDENTITY, grid, objects)

	if grid.is_empty():
		print("no tiles or objects found")
		get_tree().quit(1)
		return

	var bounds := Rect2i(grid.keys()[0], Vector2i.ZERO)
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
