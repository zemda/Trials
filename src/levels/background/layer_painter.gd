class_name LayerPainter
extends ViewQuad

const SHADER: Shader = preload("res://assets/shaders/backdrop_layers.gdshader")
const MAX_LAYERS := 6


func _init() -> void:
	super(SHADER)


func paint(theme: BackgroundTheme, sky_parallax: float) -> void:
	var painted := shader_material()
	var count := mini(theme.layers.size(), MAX_LAYERS)
	var rates := PackedVector2Array()
	var offsets := PackedVector2Array()
	var drifts := PackedFloat32Array()
	var repeats := PackedFloat32Array()
	var flash_light := PackedFloat32Array()
	for i in MAX_LAYERS:
		var layer: BackgroundLayer = theme.layers[i] if i < count else BackgroundLayer.new()
		painted.set_shader_parameter(StringName("layer_%d" % i), layer.texture)
		rates.append(Vector2.ONE * (1.0 - sky_parallax) if layer.pinned_to_sky else layer.scroll)
		offsets.append(layer.offset)
		drifts.append(layer.drift)
		repeats.append(1.0 if layer.repeat else 0.0)
		flash_light.append(layer.lit_by_flash)
	painted.set_shader_parameter(&"layer_count", count)
	painted.set_shader_parameter(&"rates", rates)
	painted.set_shader_parameter(&"offsets", offsets)
	painted.set_shader_parameter(&"drifts", drifts)
	painted.set_shader_parameter(&"repeats", repeats)
	painted.set_shader_parameter(&"flash_light", flash_light)
	painted.set_shader_parameter(&"rain", theme.rain)
	painted.set_shader_parameter(&"lightning", theme.lightning)


func set_time(seconds: float) -> void:
	shader_material().set_shader_parameter(&"now", seconds)
