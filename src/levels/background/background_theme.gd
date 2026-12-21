class_name BackgroundTheme
extends Resource

enum Kind { SKY, WALLS }

## a sky fills the background, walls close the level in and open onto a sky where their zone ends
@export var kind := Kind.SKY
## parameters of the sky or wall shader, textures included
@export var params: Dictionary[StringName, Variant] = {}
## silhouettes in front of a sky, back to front
@export var layers: Array[BackgroundLayer] = []
## alpha sets how heavy it is
@export var rain := Color(0.0, 0.0, 0.0, 0.0)
## alpha sets how bright the flashes are
@export var lightning := Color(0.0, 0.0, 0.0, 0.0)
## multiplies everything drawn in the level, white leaves it alone
@export var light_tint := Color.WHITE
## how the level's objects look in this map, none keeps the classic art
@export var kit: MapKit
## the depth dressing of levels in this map, none when the map has none
@export var depth_scene: PackedScene
## the foreground set added to that dressing
@export var foreground: PackedScene


func apply(target: ShaderMaterial) -> void:
	for param in params:
		target.set_shader_parameter(param, params[param])


func has_layers() -> bool:
	return not layers.is_empty() or rain.a > 0.0 or lightning.a > 0.0


func layers_at(depth_quality: int) -> Array[BackgroundLayer]:
	return layers.filter(func(layer: BackgroundLayer) -> bool: return depth_quality == DepthQuality.FULL or not layer.full_depth_only)
