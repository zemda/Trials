extends DepthLayer

const DUST := preload("res://assets/shaders/stone/city_dust.tres")
const GRAINS := 3 * 28 * 17

var _grains := MultiMesh.new()


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_grains.mesh = quad
	_grains.instance_count = GRAINS
	material = DUST


func build(_context: DepthContext) -> void:
	visibility_layer = PlayShapes.SHADOWLESS
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, ScreenQuad.EVERYWHERE)


func _draw() -> void:
	draw_multimesh(_grains, null)
