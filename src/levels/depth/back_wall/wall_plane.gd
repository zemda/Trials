class_name WallPlane
extends VistaPlane
## The back wall as a sheet: it ends where the rock is far and is open where it has windows.

const WALL := preload("res://assets/shaders/depth/vista_wall.gdshader")
const WINDOW := preload("res://assets/shaders/depth/wall_window.gdshader")

var layer: BackWallLayer


func _paint(context: DepthContext) -> ShaderMaterial:
	var stone := layer.wall_texture.get_image()
	stone.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	side_tone = stone.get_pixel(0, 0) * layer.brightness
	var paint := _face(WALL, context)
	paint.set_shader_parameter(&"wall_tex", layer.wall_texture)
	paint.set_shader_parameter(&"erosion", layer.erosion)
	paint.set_shader_parameter(&"ragged", layer.ragged)
	paint.set_shader_parameter(&"brightness", layer.brightness)
	paint.set_shader_parameter(&"rim_color", layer.rim_color)
	return paint


func add_window(window: WallWindow, context: DepthContext) -> void:
	var place := (window.global_position * near_scale).round()
	window.reparent(self, false)
	window.position = place
	var glass := _face(WINDOW, context)
	glass.set_shader_parameter(&"picture", window.texture)
	glass.set_shader_parameter(&"corner", place + window.get_rect().position)
	window.material = glass
	window.show()
