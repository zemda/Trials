class_name ChainMount
extends Node2D

## How far up something to hang from is looked for.
@export var reach := 4096.0
## Rod length when there is nothing above to hang from, the chain runs on out of view.
@export var open_drop := 1600.0
## Areas the rod must not cross, it ends under them without a bracket.
@export var blocking_groups: Array[StringName] = [&"level_exit", &"teleport", &"Hookable", &"ride_hook"]

## Kit art the rod is drawn from, the same links the hung chain is made of.
@export var link_key := &"chain_link"
const LINK_TEXTURE := preload("res://assets/sprites/player/hook/link.png")

## Only draws when there is nothing above to hang from, for things that already sit on their own mount.
@export var only_open := false

@onready var _rod: ChainRod = $Rod
@onready var _bracket: Sprite2D = $Bracket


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
	var open := length > reach
	if only_open and not open:
		queue_free()
		return
	if open:
		length = open_drop
	_rod.length = length
	_bracket.position.y = -length
	_bracket.visible = held and not open


func _dress_rod(hung: Node) -> void:
	_rod.texture = MapKit.texture_for(self, link_key, LINK_TEXTURE)
	var spacing: Variant = hung.get(&"segment_spacing")
	if spacing != null:
		_rod.spacing = spacing
	if hung.has_method(&"link_tint"):
		_rod.modulate = hung.call(&"link_tint")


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
