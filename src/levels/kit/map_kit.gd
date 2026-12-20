class_name MapKit
extends Resource

const Background := preload("res://levels/background/background.gd")
const BLACK_FILL := preload("res://assets/shaders/depth/black_fill.gdshader")
const META := &"map_kit"

const CHECKPOINT := &"checkpoint"
const CHECKPOINT_GLOW := &"checkpoint_glow"
const TELEPORT_FRAME := &"teleport_frame"
const HOOK_RAIL := &"hook_rail"
const HOOK_CAP := &"hook_cap"
const HOOK_MOUNT := &"hook_mount"
const RAIL_BODY := &"rail_body"
const RAIL_WHEEL := &"rail_wheel"
const CHAIN_LINK := &"chain_link"
const CRATE := &"crate"
const HOOK_RAIL_FRAGILE := &"hook_rail_fragile"
const HOOK_CAP_FRAGILE := &"hook_cap_fragile"
const SPRING_BASE := &"spring_base"
const SPRING_COIL := &"spring_coil"
const SPRING_PAD := &"spring_pad"
const CRACKED_BLOCK := &"cracked_block"
const CRUSHER_SHELL := &"crusher_shell"
const RAIL_CAP := &"rail_cap"
const GATE_TILE := &"gate_tile"
const BRIDGE_TILE := &"bridge_tile"
const GATE_HOUSING := &"gate_housing"
const PLATE_HOUSING := &"plate_housing"

## replacements for the classic art, keys missing here keep the classic look
@export var textures: Dictionary[StringName, Texture2D] = {}
## what the back plates of static objects are multiplied with
@export var plate_tint := Color(0.1, 0.11, 0.14, 1.0)
## how the solid blocks of the map are drawn, the depth theme's own skin when empty
@export var block_skin: TileSkin

var _fill_material: ShaderMaterial


## the kit of the level a node is in, null for classic looks
static func of(node: Node) -> MapKit:
	var background := background_of(node)
	if background == null:
		return null
	if not background.has_meta(META):
		var kit := _load(background)
		# set_meta drops a null, false marks a level without kit
		background.set_meta(META, kit if kit != null else false)
	var cached: Variant = background.get_meta(META)
	return cached if cached is MapKit else null


static func background_of(node: Node) -> Background:
	var level := node
	while level != null:
		var background := level.get_node_or_null("Background") as Background
		if background != null:
			return background
		level = level.get_parent()
	return null


## the kit's texture for a sprite, its current one when the kit has none
static func dress(sprite: Sprite2D, key: StringName) -> void:
	sprite.texture = texture(sprite, key, sprite.texture)


## art drawn in black gets the kit's block fill behind its colours, classic when the level has no block skin
static func dress_fill(item: CanvasItem) -> void:
	var kit := of(item)
	if kit != null and kit.block_skin != null and kit.block_skin.fill != null:
		item.material = kit._black_fill()


## the kit's texture for a key, the given classic one when the level has no kit or no such key
static func texture(node: Node, key: StringName, classic: Texture2D) -> Texture2D:
	var kit := of(node)
	return classic if kit == null else kit.textures.get(key, classic)


func has(key: StringName) -> bool:
	return textures.has(key)


func _black_fill() -> ShaderMaterial:
	if _fill_material == null:
		_fill_material = ShaderMaterial.new()
		_fill_material.shader = BLACK_FILL
		_fill_material.set_shader_parameter("fill", block_skin.fill)
		_fill_material.set_shader_parameter("tint", block_skin.tint)
	return _fill_material


static func _load(background: Background) -> MapKit:
	if GameOptions.depth_quality() == DepthQuality.OFF:
		return null
	return Background.theme_of(background.scenery).kit
