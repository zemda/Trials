class_name LayerPainter
extends ViewQuad

const SHADER: Shader = preload("res://assets/shaders/backdrop_layers.gdshader")
# a web browser promises 16 texture units and the engine keeps 8 of them
const MAX_LAYERS := 8


func _init() -> void:
	super(SHADER)


func paint(theme: BackgroundTheme, sky_parallax: float) -> void:
	_paint_layers(theme, theme.layers_at(GameOptions.depth_quality()), sky_parallax)


## the rain and the lightning alone, for what hides the backdrop
func paint_weather(theme: BackgroundTheme, backdrop_height: float) -> void:
	_paint_layers(theme, [], 0.0)
	shader_material().set_shader_parameter(&"backdrop_height", backdrop_height)


func _paint_layers(theme: BackgroundTheme, layers: Array[BackgroundLayer], sky_parallax: float) -> void:
	var painted := shader_material()
	if layers.size() > MAX_LAYERS:
		push_warning("%s has %d layers, only the first %d are drawn" % [theme.resource_path.get_file(), layers.size(), MAX_LAYERS])
	var count := mini(layers.size(), MAX_LAYERS)
	var rates := PackedVector2Array()
	var offsets := PackedVector2Array()
	var drifts := PackedFloat32Array()
	var repeats := PackedFloat32Array()
	var loop_rows := PackedInt32Array()
	var flash_light := PackedFloat32Array()
	for i in MAX_LAYERS:
		var layer: BackgroundLayer = layers[i] if i < count else BackgroundLayer.new()
		painted.set_shader_parameter(StringName("layer_%d" % i), layer.texture)
		rates.append(Vector2.ONE * (1.0 - sky_parallax) if layer.pinned_to_sky else layer.scroll)
		offsets.append(layer.offset)
		drifts.append(layer.drift)
		repeats.append(1.0 if layer.repeat else 0.0)
		loop_rows.append(layer.loop_rows)
		flash_light.append(layer.lit_by_flash)
	painted.set_shader_parameter(&"layer_count", count)
	painted.set_shader_parameter(&"rates", rates)
	painted.set_shader_parameter(&"offsets", offsets)
	painted.set_shader_parameter(&"drifts", drifts)
	painted.set_shader_parameter(&"repeats", repeats)
	painted.set_shader_parameter(&"loop_rows", loop_rows)
	painted.set_shader_parameter(&"flash_light", flash_light)
	painted.set_shader_parameter(&"rain", theme.rain)
	painted.set_shader_parameter(&"lightning", theme.lightning)


func set_time(seconds: float) -> void:
	shader_material().set_shader_parameter(&"now", seconds)
