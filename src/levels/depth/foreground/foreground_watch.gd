class_name ForegroundWatch
extends Node

const ENEMIES_GROUP := &"Enemies"
const HOOKABLE_GROUP := &"Hookable"
const RIDE_HOOK_GROUP := &"ride_hook"
const CHECKPOINTS_GROUP := &"checkpoints"
const WATCHED_GROUPS: Array[StringName] = [DepthContext.PLAYER_GROUP, ENEMIES_GROUP, HOOKABLE_GROUP, RIDE_HOOK_GROUP, CHECKPOINTS_GROUP]
const EXIT_GROUP := &"level_exit"

var level: Node
var _watched: Array[Node2D] = []
var _hazards: Array[CollisionObject2D] = []
var _exits: Array[CollisionObject2D] = []
var _solid_cells := {}
var _hazard_mask := PhysicsLayers.mask_of(PhysicsLayers.HAZARDS)
var _tree_changed := true


func _ready() -> void:
	for body in level.find_children("*", "CollisionObject2D", true, false):
		_track(body)
	for layer in level.find_children("*", "TileMapLayer", true, false):
		_track_solid_tiles(layer)
	get_tree().node_added.connect(_track)
	get_tree().node_added.connect(_mark_tree_changed.unbind(1))
	get_tree().node_removed.connect(_mark_tree_changed.unbind(1))


func _physics_process(_delta: float) -> void:
	if _tree_changed:
		_refresh()


## true when something the player must see is inside the screen-space rect, hazards and the exit by every cell they touch
func covers(area: Rect2) -> bool:
	if _tree_changed:
		_refresh()
	return _watched.any(func(node: Node2D) -> bool:
		return area.has_point(node.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT * 0.5)) \
		or (_hazards + _exits).any(func(body: CollisionObject2D) -> bool:
			return area.intersects(_cells_around(ShapeBounds.of(body))))


func covers_ground(area: Rect2) -> bool:
	var first := _cell_of(area.position)
	var last := _cell_of(area.end)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if _solid_cells.has(Vector2i(x, y)):
				return true
	return false


func _mark_tree_changed() -> void:
	_tree_changed = true


func _refresh() -> void:
	_tree_changed = false
	_watched.clear()
	for group in WATCHED_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node2D:
				_watched.append(node)
	_exits.clear()
	for exit in get_tree().get_nodes_in_group(EXIT_GROUP):
		if exit is CollisionObject2D and level.is_ancestor_of(exit):
			_exits.append(exit)


func _track(node: Node) -> void:
	var body := node as CollisionObject2D
	if body == null or not level.is_ancestor_of(body) or not body.collision_layer & _hazard_mask:
		return
	_hazards.append(body)
	body.tree_exiting.connect(_hazards.erase.bind(body), CONNECT_ONE_SHOT)


func _track_solid_tiles(layer: TileMapLayer) -> void:
	if layer.tile_set == null or layer.tile_set.get_physics_layers_count() == 0:
		return
	for cell in layer.get_used_cells():
		_solid_cells[_cell_of(layer.to_global(layer.map_to_local(cell)))] = true


func _cells_around(rect: Rect2) -> Rect2:
	var first := (rect.position / SolidGrid.TILE).floor() * SolidGrid.TILE
	return Rect2(first, (rect.end / SolidGrid.TILE).ceil() * SolidGrid.TILE - first)


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / SolidGrid.TILE).floor())
