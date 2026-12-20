extends TrialsTest

const Background := preload("res://levels/background/background.gd")
const SKY_SHADER := "res://assets/shaders/night_sky.gdshader"
const WALL_SHADER := "res://assets/shaders/background_scenery.gdshader"
const WALL_TEXTURES: Array[StringName] = [&"wall_tex", &"far_tex", &"near_tex", &"mouth_tex"]
const ZOOM := Vector2(0.6, 0.6)
const DARK_THEMES: Array[Background.Scenery] = [
	Background.Scenery.NIGHT, Background.Scenery.STORM, Background.Scenery.DARK_FOREST, Background.Scenery.MOONLIT,
	Background.Scenery.CANYON, Background.Scenery.CRYSTAL_GROTTO, Background.Scenery.ICE_CAVERN, Background.Scenery.SUMMIT,
]
const DARK_SKY_COLOURS: Array[StringName] = [&"zenith_color", &"horizon_color"]
const DARK_WALL_COLOURS: Array[StringName] = [&"wall_light", &"wall_haze", &"shaft_color"]
const MAX_MEAN_LUMINANCE := 0.15


func _spawn(scenery: Background.Scenery) -> Background:
	var background := load("res://levels/background/background.tscn").instantiate() as Background
	background.position = Vector2(-5.0e4, -5.0e4)
	background.size = Vector2(1.0e5, 1.0e5)
	background.scenery = scenery
	add_child(background)
	return background


func _painter(background: Background, painter_name: StringName) -> Node2D:
	for child in background.get_children(true):
		if child.name == painter_name:
			return child as Node2D
	return null


func _look_at(spot: Vector2) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null or camera.get_parent() != self:
		camera = Camera2D.new()
		camera.zoom = ZOOM
		add_child(camera)
		camera.make_current()
	camera.global_position = spot
	camera.reset_smoothing()
	await physics_frames(3)
	await get_tree().process_frame


func _uniform_names(path: String) -> Array[String]:
	var names: Array[String] = []
	for uniform in (load(path) as Shader).get_shader_uniform_list():
		names.append(uniform.name)
	return names


func _row_is_one_colour(image: Image, y: int) -> bool:
	var first := image.get_pixel(0, y)
	for x in image.get_width():
		var pixel := image.get_pixel(x, y)
		if pixel.a == 0.0 and first.a == 0.0:
			continue
		if not pixel.is_equal_approx(first):
			return false
	return true


func test_every_scenery_has_a_theme_that_builds() -> void:
	var sky_uniforms := _uniform_names(SKY_SHADER)
	var wall_uniforms := _uniform_names(WALL_SHADER)
	for value: int in Background.Scenery.values():
		var choice := value as Background.Scenery
		var key: String = Background.Scenery.keys()[choice]
		var path := Background.THEMES_DIR + key.to_lower() + ".tres"
		if not check(ResourceLoader.exists(path), "%s has no theme file" % key):
			continue
		var theme := Background.theme_of(choice)
		var walls := theme.kind == BackgroundTheme.Kind.WALLS
		var uniforms := wall_uniforms if walls else sky_uniforms
		for param in theme.params:
			check(uniforms.has(String(param)) or (walls and param == &"layers"), "%s sets %s, which its shader does not have" % [key, param])
		for layer in theme.layers:
			check(layer.texture != null, "%s has a layer without a picture" % key)
		if walls:
			for texture_name in WALL_TEXTURES:
				check(theme.params.get(texture_name) is Texture2D, "%s has no %s" % [key, texture_name])

		var background := _spawn(choice)
		await get_tree().process_frame
		check(background.has_scenery() == walls, "%s builds the wrong painters" % key)
		var layers := _painter(background, &"Layers")
		check((layers != null) == theme.has_layers(), "%s layers are missing or extra" % key)
		if layers != null:
			var painted := layers.material as ShaderMaterial
			check(painted.get_shader_parameter(&"layer_count") == theme.layers.size(), "%s draws %d layers" % [key, painted.get_shader_parameter(&"layer_count")])
		background.queue_free()


func test_layers_run_on_past_their_pictures() -> void:
	for value: int in Background.Scenery.values():
		var choice := value as Background.Scenery
		var theme := Background.theme_of(choice)
		for layer in theme.layers:
			var image := layer.texture.get_image()
			var picture := "%s %s" % [Background.Scenery.keys()[choice], layer.texture.resource_path.get_file()]
			check(_row_is_one_colour(image, 0), "%s top row has more than one colour, it streaks above the picture" % picture)
			check(_row_is_one_colour(image, image.get_height() - 1), "%s bottom row has more than one colour, it streaks below the picture" % picture)
			if not layer.repeat:
				for y: int in [0, image.get_height() - 1]:
					check(image.get_pixel(0, y).a == 0.0, "%s does not repeat but its edge is not empty" % picture)


func test_layers_cover_the_view_far_away() -> void:
	var background := _spawn(Background.Scenery.NIGHT)
	await get_tree().process_frame
	var layers := _painter(background, &"Layers")
	var drawn := layers.global_transform * RenderingServer.debug_canvas_item_get_rect(layers.get_canvas_item())
	check(drawn.encloses(Rect2(-4.0e5, -4.0e5, 8.0e5, 8.0e5)), "the layers can be culled (%s)" % drawn)
	for spot: Vector2 in [Vector2(4.0e4, -4.0e4), Vector2(-4.0e4, 4.0e4)]:
		await _look_at(spot)
		check(layers.visible, "the layers hide at %s" % spot)
		check((background.material as ShaderMaterial).shader.resource_path == SKY_SHADER, "the sky is gone at %s" % spot)
	var code := (layers.material as ShaderMaterial).shader.code
	check(code.contains("skip_vertex_transform") and code.contains("clamp(p.y"), "the layers are not stretched over the view or stop at their pictures")
	background.queue_free()


func test_backdrop_height_reaches_the_sky_and_its_layers() -> void:
	var background := _spawn(Background.Scenery.NIGHT)
	await get_tree().process_frame
	background.backdrop_height = -700.0
	var layers := _painter(background, &"Layers").material as ShaderMaterial
	check_near((background.material as ShaderMaterial).get_shader_parameter(&"backdrop_height"), -700.0, 0.01, "the sky ignores the backdrop height")
	check_near(layers.get_shader_parameter(&"backdrop_height"), -700.0, 0.01, "the layers ignore the backdrop height")
	background.queue_free()


func test_a_zone_picks_its_theme_on_each_side() -> void:
	var background := _spawn(Background.Scenery.SUMMIT)
	background.zone_scenery = Background.Scenery.CAVE
	background.zone_below = 0.0
	var summit := Background.theme_of(Background.Scenery.SUMMIT)
	await _look_at(Vector2(0.0, -3000.0))
	var sky := background.material as ShaderMaterial
	check(sky.shader.resource_path == SKY_SHADER, "above the line the summit sky is gone")
	check_near(sky.get_shader_parameter(&"horizon_top"), summit.params[&"horizon_top"], 0.01, "above the line the sky is not the summit one")
	check(_painter(background, &"Layers").visible, "above the line the summit layers hide")
	check(not _painter(background, &"Scenery").visible, "above the line the cave shows")

	await _look_at(Vector2(0.0, 3000.0))
	check((background.material as ShaderMaterial).shader.resource_path == WALL_SHADER, "below the line the cave does not fill the view")
	check(not _painter(background, &"Layers").visible, "below the line the summit layers still draw")

	await _look_at(Vector2(0.0, 0.0))
	check(background.material == sky, "on the line the sky is not behind the cave mouth")
	check(_painter(background, &"Scenery").visible and _painter(background, &"Layers").visible, "on the line both sides should show")

	background.scenery = Background.Scenery.FOUNDRY
	background.zone_scenery = Background.Scenery.STORM
	background.zone_below = INF
	background.zone_rect = Rect2(-2000.0, -2000.0, 4000.0, 1500.0)
	var storm := Background.theme_of(Background.Scenery.STORM)
	await _look_at(Vector2(0.0, -1250.0))
	sky = background.material as ShaderMaterial
	check(sky.shader.resource_path == SKY_SHADER, "inside the storm zone the foundry still fills the view")
	check_near(sky.get_shader_parameter(&"horizon_top"), storm.params[&"horizon_top"], 0.01, "inside the zone the sky is not the storm one")
	check(_painter(background, &"Layers").visible, "inside the zone the storm layers hide")
	await _look_at(Vector2(0.0, 3000.0))
	var walls := background.material as ShaderMaterial
	check(walls.shader.resource_path == WALL_SHADER, "outside the zone the foundry does not fill the view")
	check(walls.get_shader_parameter(&"wall_tex") == Background.theme_of(Background.Scenery.FOUNDRY).params[&"wall_tex"], "outside the zone the walls are not the foundry")
	background.queue_free()


func test_level_text_names_the_theme() -> void:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/background_gallery.txt")
	var named := text.replace("\nmap:", "\nbackground.scenery: ice_cavern\nbackground.zone_scenery: Summit\nmap:")
	var result := LevelBuilder.build(named)
	if not check(result.errors.is_empty() and result.scene != null, "the gallery text builds: %s" % ", ".join(result.errors)):
		return
	var built := (result.scene as PackedScene).instantiate()
	check(built.get_node("Background").scenery == Background.Scenery.ICE_CAVERN, "background.scenery: ice_cavern picks the ice cavern")
	check(built.get_node("Background").zone_scenery == Background.Scenery.SUMMIT, "background.zone_scenery: Summit picks the summit")
	built.free()
	var wrong := LevelBuilder.build(text.replace("\nmap:", "\nbackground.scenery: lava\nmap:"))
	check(not wrong.errors.is_empty(), "an unknown theme name builds anyway")


func test_every_level_has_its_own_backdrop() -> void:
	var seen: Dictionary[String, String] = {}
	for level in LevelCatalog.levels:
		var root := (load(level.path) as PackedScene).instantiate()
		var background := root.get_node("Background") as Background
		var look := Background.Scenery.keys()[background.scenery] as String
		if not background.zones().is_empty():
			look += " + " + Background.Scenery.keys()[background.zone_scenery]
		check(not seen.has(look), "%s repeats the backdrop of %s (%s)" % [level.path.get_file(), seen.get(look, ""), look])
		seen[look] = level.path.get_file()
		root.free()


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
		if not layer.texture.resource_path.ends_with("moon.svg"):
			values.append(_picture_luminance(layer.texture))
	for param in WALL_TEXTURES:
		if theme.params.has(param):
			values.append(_picture_luminance(theme.params[param]))
	return values


func test_dark_themes_stay_dark() -> void:
	for choice in DARK_THEMES:
		var key: String = Background.Scenery.keys()[choice]
		var values := _theme_luminances(Background.theme_of(choice))
		var mean := 0.0
		for value in values:
			mean += value
		mean /= values.size()
		metric("dark_" + key, snappedf(mean, 0.001))
		check(mean < MAX_MEAN_LUMINANCE, "%s is too bright for a dark game (%.3f)" % [key, mean])
