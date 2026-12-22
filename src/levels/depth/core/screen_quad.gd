@abstract
class_name ScreenQuad
extends DepthLayer

const EVERYWHERE := Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6)
const CHEST_HEIGHT := 14.0

var shader_material := ShaderMaterial.new()
var light_source: Node2D


func _ready() -> void:
	super()
	material = shader_material
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, EVERYWHERE)


func _process(_delta: float) -> void:
	if is_instance_valid(light_source):
		shader_material.set_shader_parameter("light_pos", _picture * (light_source.global_position + Vector2.UP * CHEST_HEIGHT))


func hang(picture: Transform2D) -> void:
	super(picture)
	shader_material.set_shader_parameter("mirror_sum", picture.origin.y)


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE)
