class_name InRow
extends Node2D

const FILLS := &"fills_row"
const BEFORE_Z := 3
const BEHIND_Z := -3
const BEFORE := Color(0.1, 0.12, 0.13, 0.4)
const BEHIND := Color(0.6, 0.66, 0.68, 0.75)

## px behind the play plane
@export var row := 0.0
## no house has room between these x
@export var fills := Vector2.ZERO
## its tone while he is in this row and while he is in the one behind it
@export var here := Color.WHITE
@export var before := BEFORE

var _layers: Dictionary[NodePath, int] = {}
var _tiles: Array[TileMapLayer] = []
var _counts := true


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_physics_priority = -4
	if fills != Vector2.ZERO:
		add_to_group(FILLS)
	for thing: CollisionObject2D in find_children("*", "CollisionObject2D", true, false):
		_layers[get_path_to(thing)] = thing.collision_layer
	for tiles: TileMapLayer in find_children("*", "TileMapLayer", true, false):
		_tiles.append(tiles)
		tiles.add_to_group(FloorEdge.MOVED_TILES)
	_physics_process(0.0)
	# a respawn builds the hooks again
	child_entered_tree.connect(func(_again: Node) -> void: _counts = row != HouseRows.row)


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)


func _physics_process(_delta: float) -> void:
	var counts := row == HouseRows.row
	if counts == _counts:
		return
	_counts = counts
	for thing: CollisionObject2D in find_children("*", "CollisionObject2D", true, false):
		thing.collision_layer = _layers.get(get_path_to(thing), 0) if counts else 0
	for tiles in _tiles:
		tiles.collision_enabled = counts


func _show() -> void:
	var behind := row - HouseRows.eye()
	var size := HousePainter.size_at(row)
	var center := DepthPlane.view_center(get_viewport())
	HouseRows.show_at(self, Transform2D(0.0, Vector2.ONE * size, 0.0, center * (1.0 - size)) * global_transform)
	var off := clampf(behind / HouseRows.BEHIND, -1.0, 1.0)
	modulate = here.lerp(BEHIND if off > 0.0 else before, absf(off))
	z_index = BEFORE_Z if off < -0.5 else (BEHIND_Z if off > 0.5 else 0)
