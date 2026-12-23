extends TrialsTest

const SKY_SHADER := "res://assets/shaders/night_sky.gdshader"
const WALL_SHADER := "res://assets/shaders/background_scenery.gdshader"
const WALL_TEXTURES: Array[StringName] = [&"wall_tex", &"far_tex", &"near_tex", &"mouth_tex"]
const DARK_THEMES: Array[String] = ["night", "storm", "dark_forest", "moonlit", "canyon", "crystal_grotto", "ice_cavern", "summit", "cinderdeep", "pale_chapel", "ossuary", "belfry"]
const DARK_SKY_COLOURS: Array[StringName] = [&"zenith_color", &"horizon_color"]
const DARK_WALL_COLOURS: Array[StringName] = [&"wall_light", &"wall_haze", &"shaft_color"]
const MAX_MEAN_LUMINANCE := 0.15


func _spawn(theme_name: String) -> Background:
	var background := load("res://levels/background/background.tscn").instantiate() as Background
	background.position = Vector2(-5.0e4, -5.0e4)
	background.size = Vector2(1.0e5, 1.0e5)
	background.map_theme = ThemeFiles.named(theme_name)
	add_child(background)
	return background


func _painter(background: Background, painter_name: StringName) -> Node2D:
	for child in background.get_children(true):
		if child.name == painter_name:
			return child as Node2D
	return null


func _uniform_names(path: String) -> Array[String]:
	var names: Array[String] = []
	for uniform in (load(path) as Shader).get_shader_uniform_list():
		names.append(uniform.name)
	return names


func test_every_scenery_has_a_theme_that_builds() -> void:
	var sky_uniforms := _uniform_names(SKY_SHADER)
	var wall_uniforms := _uniform_names(WALL_SHADER)
	for key in ThemeFiles.names():
		var theme := ThemeFiles.named(key)
		var walls := theme.kind == BackgroundTheme.Kind.WALLS
		var uniforms := wall_uniforms if walls else sky_uniforms
		for param in theme.params:
			check(uniforms.has(String(param)) or (walls and param == &"layers"), "%s sets %s, which its shader does not have" % [key, param])
		for layer in theme.layers:
			check(layer.texture != null, "%s has a layer without a picture" % key)
		if walls:
			for texture_name in WALL_TEXTURES:
				check(theme.params.get(texture_name) is Texture2D, "%s has no %s" % [key, texture_name])

		var background := _spawn(key)
		await get_tree().process_frame
		check(background.has_scenery() == walls, "%s builds the wrong painters" % key)
		var layers := _painter(background, &"Layers")
		check((layers != null) == theme.has_layers(), "%s layers are missing or extra" % key)
		if layers != null:
			var painted := layers.material as ShaderMaterial
			check(painted.get_shader_parameter(&"layer_count") == theme.layers.size(), "%s draws %d layers" % [key, painted.get_shader_parameter(&"layer_count")])
		background.queue_free()


func _luminance(colour: Color) -> float:
	return 0.2126 * colour.r + 0.7152 * colour.g + 0.0722 * colour.b


func _picture_luminance(texture: Texture2D) -> float:
	var image := texture.get_image()
	var total := 0.0
	var weight := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			total += _luminance(pixel) * pixel.a
			weight += pixel.a
	return total / maxf(weight, 1.0)


func _theme_luminances(theme: BackgroundTheme) -> Array[float]:
	var values: Array[float] = []
	for param in DARK_SKY_COLOURS:
		if theme.params.has(param):
			values.append(_luminance(theme.params[param]))
	for param in DARK_WALL_COLOURS:
		if theme.params.has(param):
			values.append(_luminance(theme.params[param]))
	for layer in theme.layers:
		if not layer.texture.resource_path.get_basename().ends_with("moon"):
			values.append(_picture_luminance(layer.texture))
	for param in WALL_TEXTURES:
		if theme.params.has(param):
			values.append(_picture_luminance(theme.params[param]))
	return values


func test_dark_themes_stay_dark() -> void:
	for key in DARK_THEMES:
		var values := _theme_luminances(ThemeFiles.named(key))
		var mean := 0.0
		for value in values:
			mean += value
		mean /= values.size()
		metric("dark_" + key, snappedf(mean, 0.001))
		check(mean < MAX_MEAN_LUMINANCE, "%s is too bright for a dark game (%.3f)" % [key, mean])
