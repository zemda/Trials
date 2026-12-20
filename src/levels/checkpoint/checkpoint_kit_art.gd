class_name CheckpointKitArt
extends Node2D

## where the flame sits against the checkpoint's origin, every kit draws it there
const FLAME := Vector2(0.0, -45.0)
## the checkpoint stands on the ground this far below its origin
const GROUND := 17.0

var _glow: Sprite2D


func _init(kit: MapKit, origin: Vector2) -> void:
	position = origin
	add_child(_sprite(kit.textures[MapKit.CHECKPOINT]))
	_glow = _sprite(kit.textures[MapKit.CHECKPOINT_GLOW])
	add_child(_glow)


func set_glow(color: Color) -> void:
	_glow.modulate = color


func _sprite(texture: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() / 2.0, GROUND - texture.get_height())
	return sprite
