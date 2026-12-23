class_name DoubleLook
extends RefCounted

const SHADER := preload("res://assets/shaders/double.gdshader")
const HIDE_LIGHT := 0.08
const HIDE_GREY := 0.5


static func material_for(node: Node) -> ShaderMaterial:
	var edge := MapKit.double_edge_of(node)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"edge", edge)
	look.set_shader_parameter(&"hide", _hide(edge))
	return look


static func _hide(edge: Color) -> Color:
	var straight := edge.srgb_to_linear()
	var light := straight.get_luminance()
	var muted := straight.lerp(Color(light, light, light), HIDE_GREY)
	return (muted * (HIDE_LIGHT / muted.get_luminance())).linear_to_srgb()
