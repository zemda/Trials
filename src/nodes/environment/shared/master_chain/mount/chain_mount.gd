class_name ChainMount
extends Node2D

## How far up something to hang from is looked for.
@export var reach := 4096.0
## Longest chain run up to a ceiling, anything further hangs from its own holder.
@export var max_hang := 160.0
## Chain between the hung thing and its holder.
@export var holder_drop := 24.0
## How near beside and how far over the hung top the route may pass and the chain still runs up to a ceiling.
@export var route_margin := Vector2(16.0, 8.0)
## Areas the rod must not cross, it ends under them without a bracket.
@export var blocking_groups: Array[StringName] = [LevelDoneArea.GROUP, &"teleport", GrapplingHook.HOOKABLE, GrapplingHook.RIDE]

## Kit art the rod is drawn from, the same links the hung chain is made of.
@export var link_key := &"chain_link"
const LINK_TEXTURE := preload("res://assets/sprites/player/hook/link.png")
## Rods of things that are no chain themselves sit back, so only what can be grabbed reads bright.
@export var rod_tint := Color(0.6, 0.6, 0.68)

## Only draws when it hangs from its own holder, for things that already sit on their own mount.
@export var holder_only := false
## The recorded route of the level, read from the level's guide when not set.
@export var route: Guide

static var _guide_path := ""
static var _guide: Guide

@onready var _rod: ChainRod = $Rod
@onready var _bracket: Sprite2D = $Bracket
@onready var _holder: Sprite2D = $Holder


func _ready() -> void:
	global_rotation = 0.0
	await get_tree().physics_frame
	var hung: Node = get_parent()
	_dress_rod(hung)
	var level: Node = LevelManager.of(self)
	if level == null:
		level = get_tree().root
	var length := INF
	var held := false
	for layer: TileMapLayer in level.find_children("*", "TileMapLayer", true, false):
		var gap := _gap_to_tile(layer)
		if gap < length:
			length = gap
			held = true
	for body: CollisionObject2D in level.find_children("*", "CollisionObject2D", true, false):
		var solid := body is StaticBody2D or body is AnimatableBody2D
		if hung.is_ancestor_of(body) or body == hung.get_parent() or not (solid or _blocks(body)):
			continue
		var gap := _gap_to(ShapeBounds.of(body))
		if gap < length:
			length = gap
			held = solid
	var to_ceiling := length <= _holder_room() or (held and length <= max_hang and not _on_route(level, length))
	if holder_only and to_ceiling:
		queue_free()
		return
	if not to_ceiling:
		length = holder_drop
		held = false
	_rod.length = length
	_bracket.position.y = -length
	_bracket.visible = held
	_holder.position.y = -length
	_holder.offset = Vector2(-_holder.texture.get_width() * 0.5, -_holder.texture.get_height())
	_holder.visible = not to_ceiling


## where something has to hold it up, not finite when it hangs from a ceiling
func holder_top() -> Vector2:
	return _holder.global_position + Vector2(0.0, _holder.offset.y) if _holder.visible else Vector2.INF


func _dress_rod(hung: Node) -> void:
	_rod.texture = MapKit.texture_for(self, link_key, LINK_TEXTURE)
	var spacing: Variant = hung.get(&"segment_spacing")
	if spacing != null:
		_rod.spacing = spacing
	_rod.modulate = hung.call(&"link_tint") if hung.has_method(&"link_tint") else rod_tint


func _holder_room() -> float:
	return holder_drop + _holder.texture.get_height()


func _on_route(level: Node, length: float) -> bool:
	var guide := route if route != null else _level_guide(level)
	if guide == null:
		return false
	var area := Rect2(global_position + Vector2(-route_margin.x, -length), Vector2(route_margin.x * 2.0, maxf(length - route_margin.y, 0.0)))
	return guide.passes(area)


static func _level_guide(level: Node) -> Guide:
	if level.scene_file_path != _guide_path:
		_guide_path = level.scene_file_path
		_guide = Guide.load_for(_guide_path) if not _guide_path.is_empty() else null
	return _guide


func _blocks(body: CollisionObject2D) -> bool:
	return blocking_groups.any(func(group: StringName) -> bool: return body.is_in_group(group))


func _gap_to(bounds: Rect2) -> float:
	var gap := global_position.y - bounds.end.y
	if gap < 0.0 or global_position.x < bounds.position.x or global_position.x > bounds.end.x:
		return INF
	return gap


## any drawn cell counts, solid or not
func _gap_to_tile(layer: TileMapLayer) -> float:
	if layer.tile_set == null or not layer.is_visible_in_tree():
		return INF
	var tile := Vector2(layer.tile_set.tile_size) * layer.global_scale.abs()
	for step in ceili(reach / tile.y) + 1:
		var cell := layer.local_to_map(layer.to_local(global_position + Vector2.UP * (tile.y * step + 0.5)))
		if layer.get_cell_source_id(cell) != -1:
			var underside := layer.to_global(layer.map_to_local(cell)).y + tile.y * 0.5
			return maxf(global_position.y - underside, 0.0)
	return INF
