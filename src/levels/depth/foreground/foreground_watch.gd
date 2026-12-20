class_name ForegroundWatch
extends Node

const GROUP := &"foreground_watch"
const HAZARD_LAYER := 1 << 2
const SOLID_BLOCK := 32.0
const WATCHED_GROUPS: Array[StringName] = [&"Player", &"Enemies", &"Hookable", &"ride_hook"]

var level: Node
var _watched: Array[Node2D] = []
var _hazards: Array[CollisionObject2D] = []
var _solid_blocks := {}


func _ready() -> void:
	add_to_group(GROUP)
	for body in level.find_children("*", "CollisionObject2D", true, false):
		_track(body)
	for layer in level.find_children("*", "TileMapLayer", true, false):
		_track_solid_tiles(layer)
	get_tree().node_added.connect(_track)
	_refresh()


func _physics_process(_delta: float) -> void:
	_refresh()


## true when something the player must see or stand on is inside the screen-space rect
func covers(area: Rect2) -> bool:
	return _watched.any(func(node: Node2D) -> bool:
		return area.has_point(node.global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT * 0.5)) \
		or _covers_solid_tile(area) \
		or _hazards.any(func(body: CollisionObject2D) -> bool:
			return area.intersects(_shape_bounds(body)))


func _refresh() -> void:
	_watched.clear()
	for group in WATCHED_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node2D:
				_watched.append(node)


func _track(node: Node) -> void:
	var body := node as CollisionObject2D
	if body == null or not level.is_ancestor_of(body) or not body.collision_layer & HAZARD_LAYER:
		return
	_hazards.append(body)
	body.tree_exiting.connect(_hazards.erase.bind(body), CONNECT_ONE_SHOT)


func _shape_bounds(body: CollisionObject2D) -> Rect2:
	var bounds := Rect2(body.global_position, Vector2.ZERO)
	for owner_id in body.get_shape_owners():
		var shape_transform := body.global_transform * body.shape_owner_get_transform(owner_id)
		for index in body.shape_owner_get_shape_count(owner_id):
			bounds = bounds.merge(shape_transform * body.shape_owner_get_shape(owner_id, index).get_rect())
	return bounds


func _track_solid_tiles(layer: TileMapLayer) -> void:
	if layer.tile_set == null or layer.tile_set.get_physics_layers_count() == 0:
		return
	for cell in layer.get_used_cells():
		_solid_blocks[_block_of(layer.to_global(layer.map_to_local(cell)))] = true


func _covers_solid_tile(area: Rect2) -> bool:
	var first := _block_of(area.position)
	var last := _block_of(area.end)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if _solid_blocks.has(Vector2i(x, y)):
				return true
	return false


func _block_of(point: Vector2) -> Vector2i:
	return Vector2i((point / SOLID_BLOCK).floor())
