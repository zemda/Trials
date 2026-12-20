class_name ChainMount
extends Node2D

## How far up something to hang from is looked for.
@export var reach := 4096.0
## Rod length up to the anchor piece when there is nothing above to hang from.
@export var open_drop := 24.0
## Areas the rod must not cross, it ends under them without a bracket.
@export var blocking_groups: Array[StringName] = [&"level_exit", &"teleport", &"Hookable", &"ride_hook"]

## Only draws when there is nothing above to hang from, for things that already sit on their own mount.
@export var only_open := false

@onready var _rod: Sprite2D = $Rod
@onready var _bracket: Sprite2D = $Bracket
@onready var _anchor: Sprite2D = $Anchor
@onready var _block: Sprite2D = $Block


func _ready() -> void:
	global_rotation = 0.0
	await get_tree().physics_frame
	var hung: Node = get_parent()
	var level: Node = hung.owner if hung.owner else get_tree().root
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
	var open := is_inf(length)
	if only_open and not open:
		queue_free()
		return
	if open:
		length = open_drop
		_anchor.offset = Vector2(-_anchor.texture.get_width() * 0.5, -_anchor.texture.get_height())
	_rod.region_rect = Rect2(0.0, 0.0, _rod.texture.get_width(), length)
	_rod.position.y = -length
	_bracket.position.y = -length
	_bracket.visible = held
	_anchor.position.y = -length
	_anchor.visible = open
	_block.position.y = -length
	_block.visible = open
	if open:
		_dress_block()


## a darker, non solid piece of the map's own ground behind the cap so the chain reads as held
func _dress_block() -> void:
	var kit := MapKit.of(self)
	if kit == null or kit.block_skin == null or kit.block_skin.fill == null:
		return
	_block.texture = kit.block_skin.fill
	_block.region_enabled = true
	_block.region_rect = Rect2(16, 16, 32, 20)
	_block.modulate = kit.plate_tint.lerp(Color.WHITE, 0.25)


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
