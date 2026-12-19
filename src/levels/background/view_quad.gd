class_name ViewQuad
extends Node2D

const FAR_AWAY := 1.0e6


func _init(shader: Shader) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var painted := ShaderMaterial.new()
	painted.shader = shader
	material = painted
	# the shader stretches the quad over the view, so it must never be culled
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-FAR_AWAY, -FAR_AWAY, 2.0 * FAR_AWAY, 2.0 * FAR_AWAY))


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE)


func shader_material() -> ShaderMaterial:
	return material as ShaderMaterial
