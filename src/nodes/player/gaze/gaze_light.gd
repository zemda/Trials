class_name GazeLight
extends ScreenQuad
## What he looks at lies in a pale light, the half behind his back in shade.

const SHADER := preload("res://assets/shaders/stone/gaze_light.gdshader")

## s the light needs to come round with him
@export_range(0.01, 1.0) var sweep := 0.1
@export var shade := Color(0.3, 0.42, 0.5)

var _gaze: PlayerGaze
var _side := 1.0


func build(context: DepthContext) -> void:
	# a light throws no shadow
	visibility_layer = PlayShapes.SHADOWLESS
	shader_material.shader = SHADER
	shader_material.set_shader_parameter(&"shade", shade)
	shader_material.set_shader_parameter(&"solid_mask", context.grid.to_texture())
	shader_material.set_shader_parameter(&"grid_origin", context.grid.world_origin)
	shader_material.set_shader_parameter(&"cell_size", float(SolidGrid.TILE))
	_gaze = PlayerGaze.of(self)
	_side = _gaze.side


func _process(delta: float) -> void:
	if _gaze == null:
		return
	_side = move_toward(_side, _gaze.side, delta * 2.0 / sweep)
	shader_material.set_shader_parameter(&"side", _side)
	shader_material.set_shader_parameter(&"eyes", _gaze.eyes())
