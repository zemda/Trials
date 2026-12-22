class_name PlaceLight
extends Resource

## share of the light a still picture takes, it has no blocks to cast shadows on it
const STILL_LIT := 0.6
const LIFE_SATURATION := 0.45

## how far a shadow moves sideways and down per unit of depth, in px
@export var slope := Vector2(150.0, 190.0)
## multiplies what the light reaches
@export var light := Color(1.0, 1.0, 1.0)
## multiplies what lies in shadow
@export var shade := Color(0.4, 0.4, 0.4)
@export_range(0.01, 0.5) var softness := 0.12
## how bright the sides of the front blocks get where they face the light
@export_range(0.0, 2.0) var edge_gain := 0.5
## falls on creatures instead of the light and the edge of the map, for one whose backdrop has the colour they would get
@export var on_creatures := Color.TRANSPARENT
## the light creatures carry, none is the opposite of the light of the map
@export var life := Color.TRANSPARENT
@export_group("Daylight")
## what is left of the light and its colour, from the first height of the span to the second, none leaves all of it
@export var daylight: Gradient
## heights of the view between which it goes
@export var daylight_span := Vector2(0.0, -4000.0)
@export_group("Haze")
## what everything fades to with depth, in the light and out of it
@export var haze_light := Color(0.2, 0.2, 0.2)
@export var haze_shade := Color(0.1, 0.1, 0.1)
@export var haze_density := 0.9
## world heights between which mist thickens, and how thick it gets
@export var mist_span := Vector2(1.0e6, 2.0e6)
@export var mist_density := 0.0
@export_group("Beams")
## one row, cuts the light into beams across the way it falls, none lets it in everywhere
@export var beams: Texture2D
## world px the row covers before it repeats
@export var beams_span := 1024.0
## what still arrives between the beams
@export_range(0.0, 1.0) var beams_floor := 0.0
## px the beams wander to and fro
@export var beams_drift := 0.0


## what a still picture at this apparent size is multiplied by, half in the light and half behind the haze
func light_on_still(scale: float) -> Color:
	return shade.lerp(light, STILL_LIT) * (1.0 - _haze_at(scale))


## and what is added to it
func haze_on_still(scale: float) -> Color:
	return haze_shade.lerp(haze_light, STILL_LIT) * _haze_at(scale)


func life_color() -> Color:
	return life if life.a > 0.0 else Color.from_hsv(fposmod(light.h + 0.5, 1.0), minf(light.s, LIFE_SATURATION), 1.0)


func _haze_at(scale: float) -> float:
	return 1.0 - exp(-haze_density * (1.0 / scale - 1.0))


## the light a view at this height gets, white when nothing is taken away
func daylight_at(height: float) -> Color:
	return Color.WHITE if daylight == null else daylight.sample(clampf(inverse_lerp(daylight_span.x, daylight_span.y, height), 0.0, 1.0))


func apply(target: ShaderMaterial, context: DepthContext) -> void:
	target.set_shader_parameter(&"front_mask", context.front_mask)
	target.set_shader_parameter(&"front_origin", context.grid.world_origin)
	target.set_shader_parameter(&"front_cell", float(SolidGrid.TILE))
	target.set_shader_parameter(&"front_depth", 1.0 / context.back_scale - 1.0)
	if context.wall_scale > 0.0:
		target.set_shader_parameter(&"wall_depth", 1.0 / context.wall_scale - 1.0)
	if context.shapes != null:
		context.shapes.lay_on(target)
	target.set_shader_parameter(&"light_slope", slope)
	target.set_shader_parameter(&"light_tint", light)
	target.set_shader_parameter(&"shade_tint", shade)
	target.set_shader_parameter(&"light_soft", softness)
	target.set_shader_parameter(&"haze_light", haze_light)
	target.set_shader_parameter(&"haze_shade", haze_shade)
	target.set_shader_parameter(&"haze_density", haze_density)
	target.set_shader_parameter(&"mist_span", mist_span)
	target.set_shader_parameter(&"mist_density", mist_density)
	if beams != null:
		target.set_shader_parameter(&"beams", beams)
		target.set_shader_parameter(&"beams_span", beams_span)
		target.set_shader_parameter(&"beams_floor", beams_floor)
		target.set_shader_parameter(&"beams_drift", beams_drift)
