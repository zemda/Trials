class_name BackgroundTheme
extends Resource

enum Kind { SKY, WALLS }

## a sky fills the background, walls close the level in and open onto a sky where their zone ends
@export var kind := Kind.SKY
## parameters of the sky or wall shader, textures included
@export var params: Dictionary[StringName, Variant] = {}
## silhouettes in front of a sky, back to front
@export var layers: Array[BackgroundLayer] = []
## in front of those, only with depth off, for what its vistas would show
@export var flat_layers: Array[BackgroundLayer] = []
## alpha sets how heavy it is
@export var rain := Color(0.0, 0.0, 0.0, 0.0)
## alpha sets how bright the flashes are
@export var lightning := Color(0.0, 0.0, 0.0, 0.0)
## multiplies everything drawn in the level, white leaves it alone
@export var light_tint := Color.WHITE
## how the level's objects look in this map, none keeps the classic art
@export var kit: MapKit
## how the level sounds in this map, none leaves it silent
@export var sound: SoundKit
## the depth dressing of levels in this map, none when the map has none
@export var depth_scene: PackedScene
## the foreground set added to that dressing
@export var foreground: PackedScene


func apply(target: ShaderMaterial) -> void:
	for param in params:
		target.set_shader_parameter(param, params[param])


## a walled map with a far picture is hung like a sky once depth is off
func draws_walls() -> bool:
	return kind == Kind.WALLS and (flat_layers.is_empty() or GameOptions.depth_quality() != DepthQuality.OFF)


func has_layers() -> bool:
	var flat := not flat_layers.is_empty() and GameOptions.depth_quality() == DepthQuality.OFF
	return flat or not layers.is_empty() or rain.a > 0.0 or lightning.a > 0.0


func layers_at(depth_quality: int) -> Array[BackgroundLayer]:
	var drawn := layers.duplicate()
	if depth_quality == DepthQuality.OFF:
		drawn.append_array(flat_layers)
	return drawn.filter(func(layer: BackgroundLayer) -> bool: return depth_quality == DepthQuality.FULL or not layer.full_depth_only)
