@abstract
class_name ScreenQuad
extends DepthLayer

const FAR_AWAY := 1.0e6
const CHEST_HEIGHT := 14.0

var shader_material := ShaderMaterial.new()
var light_source: Node2D


func _ready() -> void:
	super()
	material = shader_material
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-FAR_AWAY, -FAR_AWAY, 2.0 * FAR_AWAY, 2.0 * FAR_AWAY))


func _process(_delta: float) -> void:
	if is_instance_valid(light_source):
		shader_material.set_shader_parameter("light_pos", light_source.global_position + Vector2.UP * CHEST_HEIGHT)


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE)
