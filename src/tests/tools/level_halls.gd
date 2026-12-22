class_name LevelHalls
extends RefCounted
## Writes the parts of a level that can turn over a second time: upside down below the map, or turned by a quarter where a wall becomes the floor.

const TILE := LevelCells.TILE
const SCENE := "res://nodes/environment/world/turn/turning_halls.tscn"
const NERVE := "res://nodes/environment/world/turn/nerve.tscn"
const FLAG_PICTURE := "res://nodes/environment/world/turn/flag_picture.tscn"
## in this group are the things that go over with the player, so there is one of them for both halls
const LOOSE := &"loose"
## free rows between the map and the copies
const GAP := 14
## what stands in both halls as it is, the clocks of the two run together
const DOUBLED: Array[String] = [
	LevelBuilder.DONE_SCENE,
	"res://nodes/environment/traps/spikes.tscn",
	"res://nodes/environment/traps/rail_saw/rail_saw.tscn",
	"res://nodes/environment/world/hook_point/HookPoint.tscn",
	FLAG_PICTURE,
]
const FLIPPED := TileSetAtlasSource.TRANSFORM_FLIP_V
## what may stand on a ceiling, the copy is where it belongs then
const CEILING := "CF"

var errors: PackedStringArray = []

var _parts: Array[Rect2i] = []
var _frames: Array[Rect2i] = []
var _quarters: Array[Dictionary] = []
var _rows := 0


## turn: x,y,w,h;x,y,w,h   frame: the same   quarter: x,y,w,h>x,y;...
static func from_header(header: Dictionary) -> LevelHalls:
	var halls := LevelHalls.new()
	for text: String in str(header.get("turn", [""])[0]).split(";", false):
		halls._parts.append(halls._rect(text))
	for text: String in str(header.get("frame", [""])[0]).split(";", false):
		halls._frames.append(halls._rect(text))
	for text: String in str(header.get("quarter", [""])[0]).split(";", false):
		var sides := text.split(">")
		var corner := sides[1].split_floats(",") if sides.size() == 2 else PackedFloat64Array()
		if corner.size() != 2:
			halls.errors.append("quarter: expected 'x,y,w,h>x,y', got '%s'" % text)
			continue
		var from := halls._rect(sides[0])
		halls._quarters.append({"from": from, "to": Rect2i(int(corner[0]), int(corner[1]), from.size.y, from.size.x)})
	return halls


func is_empty() -> bool:
	return _parts.is_empty()


## fills in the turned parts of the map and moves what stands on a ceiling into the copy
func prepare(grid: Dictionary, bottom: int) -> void:
	var lowest := 0
	for part in _parts:
		lowest = maxi(lowest, part.end.y)
	_rows = bottom + GAP + lowest
	for quarter in _quarters:
		var from: Rect2i = quarter["from"]
		var to: Rect2i = quarter["to"]
		for x in from.size.x:
			for y in from.size.y:
				var solid: bool = grid.get(from.position + Vector2i(x, y), "") == "#"
				var target := to.position + Vector2i(from.size.y - 1 - y, x)
				if grid.get(target, "#" if solid else "") != ("#" if solid else ""):
					errors.append("quarter: cell (%d,%d) of the turned part is taken" % [target.x, target.y])
				if solid:
					grid[target] = "#"
	for part in _parts:
		_check_closed(part, grid)
	for cell: Vector2i in grid.keys():
		if CEILING.contains(grid[cell]) and grid.get(cell + Vector2i.UP, "") == "#" and _part_of(cell) >= 0:
			grid[Vector2i(cell.x, _rows - 1 - cell.y)] = grid[cell]
			grid.erase(cell)


func write(root: Node2D, base: TileMapLayer, camera: Rect2) -> void:
	_copy_ground(root, base)
	var mirror := Transform2D(Vector2.RIGHT, Vector2.UP, Vector2(0.0, _rows * TILE))
	var turned: Array[Transform2D] = []
	for quarter in _quarters:
		var from := Vector2(quarter["from"].position * TILE)
		var to := Vector2(quarter["to"].position * TILE) + Vector2(quarter["to"].size.x * TILE, 0.0)
		turned.append(Transform2D(Vector2.DOWN, Vector2.LEFT, Vector2.ZERO) * Transform2D(0.0, -from))
		turned[-1].origin += to
	var nodes := _placed(root)
	for node: Node2D in nodes.duplicate():
		var upright := Transform2D.IDENTITY if _part_of(_cell_of(node)) >= 0 else mirror
		for i in _quarters.size():
			if (_quarters[i]["from"] as Rect2i).has_point(_cell_of(node, upright)):
				nodes.append(_copy(root, node, turned[i] * upright, "Aside"))
				if node.scene_file_path == NERVE and absf(node.transform.y.x) > 0.5:
					node.set("turned_to", turned[i])
					node.set("room", _pixels(_quarters[i]["from"]))
	for node in nodes:
		if node == null or node.is_in_group(LOOSE):
			continue
		if _part_of(_cell_of(node)) >= 0 or _part_of(_cell_of(node, mirror)) >= 0:
			_copy(root, node, mirror, "Over")
	var halls := _instance(SCENE)
	halls.name = "TurningHalls"
	halls.set("mirror_sum", float(_rows * TILE))
	var frames: Array[Rect2] = []
	for frame in _frames if not _frames.is_empty() else _parts:
		frames.append(_pixels(frame).intersection(camera))
	halls.set("frames", frames)
	root.add_child(halls)
	halls.owner = root
	root.set("respawn_height", float((_rows - _highest()) * TILE + 200))


# whoever leaves a part over its edge would find nothing there in the copy
func _check_closed(part: Rect2i, grid: Dictionary) -> void:
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var corner := part.position if side.x + side.y < 0 else part.end - Vector2i.ONE
		var along := Vector2i(absi(side.y), absi(side.x))
		for i in part.size.x if side.x == 0 else part.size.y:
			var cell := corner + along * (i if side.x + side.y < 0 else -i)
			if grid.get(cell, "") != "#" and grid.get(cell + side, "") != "#" and _part_of(cell + side) < 0:
				errors.append("turn: the part %s is open at (%d,%d), it has to be closed by rock all around" % [part, cell.x, cell.y])
				break


func _placed(root: Node2D) -> Array[Node2D]:
	var nodes: Array[Node2D] = []
	for child in root.get_children():
		if child.scene_file_path == LevelBuilder.DONE_SCENE:
			nodes.append(child)
		elif LevelBuilder.CONTAINERS.has(str(child.name)):
			nodes.append_array(child.get_children())
	return nodes


func _copy_ground(root: Node2D, base: TileMapLayer) -> void:
	var copy := _instance(base.scene_file_path) as TileMapLayer
	copy.name = "turned"
	base.get_parent().add_child(copy)
	copy.owner = root
	copy.add_to_group("Wrappable", true)
	for cell in base.get_used_cells():
		if _part_of(cell) >= 0:
			copy.set_cell(Vector2i(cell.x, _rows - 1 - cell.y), base.get_cell_source_id(cell), base.get_cell_atlas_coords(cell),
					base.get_cell_alternative_tile(cell) ^ FLIPPED)


func _copy(root: Node2D, node: Node2D, map: Transform2D, suffix: String) -> Node2D:
	var path := node.scene_file_path
	var twin: Node2D
	if node is Checkpoint:
		twin = _instance(FLAG_PICTURE)
		twin.set("flag", node)
	elif node.get_parent().name == LevelBuilder.SCENE_CONTAINER or DOUBLED.has(path):
		twin = _instance(path)
		for property in node.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["usage"] & PROPERTY_USAGE_STORAGE:
				twin.set(property["name"], node.get(property["name"]))
	else:
		errors.append("%s: '%s' cannot stand in a hall that turns" % [node.name, path.get_file()])
		return null
	twin.name = node.name + suffix
	node.get_parent().add_child(twin, true)
	twin.owner = root
	twin.transform = map * node.transform
	return twin


func _cell_of(node: Node2D, map := Transform2D.IDENTITY) -> Vector2i:
	return Vector2i((map * node.position / TILE).floor())


func _instance(path: String) -> Node2D:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


func _part_of(cell: Vector2i) -> int:
	return _parts.find_custom(func(part: Rect2i) -> bool: return part.has_point(cell))


func _highest() -> int:
	return _parts.map(func(part: Rect2i) -> int: return part.position.y).min()


func _pixels(rect: Rect2i) -> Rect2:
	return Rect2(rect.position * TILE, rect.size * TILE)


func _rect(text: String) -> Rect2i:
	var numbers := text.strip_edges().split_floats(",")
	if numbers.size() != 4:
		errors.append("a part of the map is 'x,y,w,h' in cells, got '%s'" % text)
		return Rect2i()
	return Rect2i(int(numbers[0]), int(numbers[1]), int(numbers[2]), int(numbers[3]))
