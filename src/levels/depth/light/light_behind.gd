class_name LightBehind
extends Resource
## What shines through the skin of a place from outside: how much there is everywhere, and one light that stands far off.

## colours from no light to all of it
@export var heat: Texture2D
@export_range(0.0, 1.0) var standing := 0.2
## place in the world where it is seen straight ahead
@export var at := Vector2.ZERO
## apparent size of the distance it stands in, next to nothing for a sun
@export_range(0.0, 1.0, 0.01) var far_scale := 0.05
@export var power := 0.6
## px
@export var reach := 200.0
## radius of the disc one sees, none for a mere glow
@export var disc := 0.0
@export var disc_power := 0.0
## x from which it goes down, and x where nothing but dusk is left of it
@export var sets_between := Vector2.ZERO
## px it goes down for every px of the way
@export var sinks := 0.0
@export_range(0.0, 1.0) var dusk := 0.25


func apply(skin: ShaderMaterial) -> void:
	skin.set_shader_parameter(&"heat", heat)
	skin.set_shader_parameter(&"standing", standing)
	skin.set_shader_parameter(&"power", power)
	skin.set_shader_parameter(&"reach", reach)
	skin.set_shader_parameter(&"disc", disc)
	skin.set_shader_parameter(&"disc_power", disc_power)


## the texel of a plane it stands behind
func behind(plane: VistaPlane) -> Vector2:
	var center := plane.view_center()
	var down := sinks * maxf(center.x - sets_between.x, 0.0)
	return center * plane.near_scale + (at - center) * far_scale + Vector2(0.0, down)


## how much of it is still there
func left_at(center: Vector2) -> float:
	if sets_between.x >= sets_between.y:
		return 1.0
	return lerpf(1.0, dusk, smoothstep(sets_between.x, sets_between.y, center.x))
