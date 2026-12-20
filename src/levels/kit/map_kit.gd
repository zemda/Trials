class_name MapKit
extends Resource

const Background := preload("res://levels/background/background.gd")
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

## replacements for the classic art, keys missing here keep the classic look
@export var textures: Dictionary[StringName, Texture2D] = {}
## what the back plates of static objects are multiplied with
@export var plate_tint := Color(0.1, 0.11, 0.14, 1.0)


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
	var kit := of(sprite)
	if kit != null:
		sprite.texture = kit.textures.get(key, sprite.texture)


func has(key: StringName) -> bool:
	return textures.has(key)


static func _load(background: Background) -> MapKit:
	if GameOptions.depth_quality() == DepthQuality.OFF:
		return null
	return Background.theme_of(background.scenery).kit
