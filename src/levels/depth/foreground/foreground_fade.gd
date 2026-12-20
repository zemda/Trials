class_name ForegroundFade
extends Node2D

const HAZARD_LAYER := 1 << 2
const WATCHED_GROUPS: Array[StringName] = [&"Player", &"Enemies", &"Hookable", &"ride_hook"]
const LEVEL_GROUP := &"gameplay_level"
const VIEW_MARGIN := 64.0

static var _level: Node
static var _watched: Array[Node2D] = []
static var _hazards: Array[CollisionObject2D] = []

## What this piece covers, in its own space.
@export var area := Rect2(-16.0, 0.0, 32.0, 64.0)
@export_range(0.0, 1.0) var faded_alpha := 0.2
@export var margin := 14.0
@export var fade_speed := 8.0


func _ready() -> void:
	var level := _level_of(self)
	if level == _level:
		return
	_level = level
	_watched.clear()
	_hazards.clear()
	for group in WATCHED_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			_watched.append(node as Node2D)
	for body in level.find_children("*", "CollisionObject2D", true, false):
		if (body as CollisionObject2D).collision_layer & HAZARD_LAYER:
			_hazards.append(body as CollisionObject2D)


func _process(delta: float) -> void:
	var viewport := get_viewport()
	if not _screen_area().intersects(viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect().grow(VIEW_MARGIN)):
		return
	modulate.a = lerpf(modulate.a, faded_alpha if is_covered() else 1.0, 1.0 - exp(-fade_speed * delta))


func is_covered() -> bool:
	var screen_area := _screen_area()
	return _watched.any(func(node: Object) -> bool:
		return is_instance_valid(node) and screen_area.has_point((node as Node2D).global_position + Vector2.UP * ScreenQuad.CHEST_HEIGHT * 0.5)) \
		or _hazards.any(func(body: Object) -> bool:
			return is_instance_valid(body) and screen_area.intersects(_shape_bounds(body as CollisionObject2D)))


func _screen_area() -> Rect2:
	return (global_transform * area).grow(margin)


static func _level_of(node: Node) -> Node:
	while node.get_parent() != null and not node.is_in_group(LEVEL_GROUP):
		node = node.get_parent()
	return node


func _shape_bounds(body: CollisionObject2D) -> Rect2:
	var bounds := Rect2(body.global_position, Vector2.ZERO)
	for owner_id in body.get_shape_owners():
		var shape_transform := body.global_transform * body.shape_owner_get_transform(owner_id)
		for index in body.shape_owner_get_shape_count(owner_id):
			bounds = bounds.merge(shape_transform * body.shape_owner_get_shape(owner_id, index).get_rect())
	return bounds
