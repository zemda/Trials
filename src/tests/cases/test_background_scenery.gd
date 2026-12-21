extends TrialsTest

const SKY_LEVELS: Array[String] = [
	"res://levels/level01/Level01.tscn",
	"res://levels/level02/Level02.tscn",
	"res://levels/level03/Level03.tscn",
	"res://levels/level04/Level04.tscn",
]
const CAVE_LEVEL := "res://levels/level05/Level05.tscn"
const SKY_SHADER := "res://assets/shaders/night_sky.gdshader"
const SCENERY_SHADER := "res://assets/shaders/background_scenery.gdshader"
const TEXTURES: Array[String] = ["wall_tex", "far_tex", "near_tex", "mouth_tex"]


func _background(level: Node) -> Background:
	return level.get_node("Background") as Background


func _scenery(level: Node) -> Node2D:
	for child in _background(level).get_children(true):
		if child.name == &"Scenery":
			return child as Node2D
	return null


func _painter_names(background: Background) -> PackedStringArray:
	var names := PackedStringArray()
	for child in background.get_children(true):
		names.append(child.name)
	names.sort()
	return names


func _scenery_count(node: Node) -> int:
	var count := 1 if node.name == &"Scenery" and node.get_parent() is Control else 0
	for child in node.get_children(true):
		count += _scenery_count(child)
	return count


func _uniforms(scenery_material: ShaderMaterial) -> Dictionary:
	var values := {}
	for uniform in scenery_material.shader.get_shader_uniform_list():
		if uniform.name != "scenery_time":
			values[uniform.name] = scenery_material.get_shader_parameter(uniform.name)
	return values


func _reachable_view(level: Node) -> Rect2:
	var bounds := Rect2()
	var first := true
	for layer: TileMapLayer in level.find_children("*", "TileMapLayer", true, false):
		var used := layer.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var size := Vector2(layer.tile_set.tile_size)
		var rect := layer.global_transform * Rect2(Vector2(used.position) * size, Vector2(used.size) * size)
		bounds = rect if first else bounds.merge(rect)
		first = false
	var zoom: Vector2 = player().get_node("Camera2D").zoom
	var view := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height")) / zoom
	var limits := Rect2(Vector2(level.camera_limit_left, level.camera_limit_top), Vector2.ZERO)
	limits.end = Vector2(level.camera_limit_right, level.camera_limit_bottom)
	return bounds.grow_individual(view.x / 2.0, view.y / 2.0, view.x / 2.0, view.y / 2.0).intersection(limits)


func test_sky_levels_keep_only_their_sky() -> void:
	for path in SKY_LEVELS:
		var level := await load_level(path)
		var background := _background(level)
		var cave_window := background.zone_rect.has_area() and background.zone_theme.kind == BackgroundTheme.Kind.WALLS
		check(not is_finite(background.zone_below), "%s turns everything below into a zone" % path.get_file())
		check(background.has_scenery() == cave_window, "%s got rock layers outside its zone" % path.get_file())
		var expected := PackedStringArray(["Layers"]) if background.map_theme.has_layers() else PackedStringArray()
		if cave_window:
			var scenery_material := _scenery(level).material as ShaderMaterial
			check(scenery_material.get_shader_parameter("zone_count") == 1 and not scenery_material.get_shader_parameter("cave_outside"), "%s draws rock only inside its zone" % path.get_file())
			expected.append("Scenery")
			expected.sort()
		check(_painter_names(background) == expected, "%s background holds %s" % [path.get_file(), _painter_names(background)])
		check((background.material as ShaderMaterial).shader.resource_path == SKY_SHADER, "%s lost its night sky" % path.get_file())


func test_level_five_climbs_out_of_a_cave_into_the_sky() -> void:
	var level := await load_level(CAVE_LEVEL)
	var background := _background(level)
	var scenery := _scenery(level)
	if not check(scenery != null and background.has_scenery(), "level 5 has no rock layers"):
		return
	var scenery_material := scenery.material as ShaderMaterial
	check(scenery_material.shader.resource_path == SCENERY_SHADER, "the rock layers use their shader")
	check(background.zone_below > -1500.0 and background.zone_below < -700.0, "the cave opens inside the climbing shaft (%.0f)" % background.zone_below)
	check(scenery_material.get_shader_parameter("zone_count") == 1, "level 5 has one zone")
	var zones: PackedVector4Array = scenery_material.get_shader_parameter("zones")
	check_near(zones[0].y, background.zone_below, 0.01, "the cave starts at the zone height")
	check(zones[0].x < -1.0e5 and zones[0].z > 1.0e5 and zones[0].w > 1.0e5, "the zone reaches everything below that height")
	check(not scenery_material.get_shader_parameter("cave_outside"), "the cave is inside the zone")
	for texture_name in TEXTURES:
		check(scenery_material.get_shader_parameter(texture_name) is Texture2D, "%s is set" % texture_name)
	check(scenery.z_index == 0 and scenery.z_as_relative, "the rock layers draw right above the sky")


func _look_at(level: Node, spot: Vector2) -> void:
	var camera := Camera2D.new()
	camera.zoom = player().get_node("Camera2D").zoom
	level.add_child(camera)
	camera.make_current()
	camera.global_position = spot
	camera.reset_smoothing()
	await physics_frames(3)
	await get_tree().process_frame


func _drawn_by(background: Background, scenery: Node2D) -> String:
	var shader := (background.material as ShaderMaterial).shader.resource_path
	if shader == SCENERY_SHADER:
		return "background" if not scenery.visible else "both"
	return "layers" if scenery.visible else "sky"


func test_cave_is_drawn_once_where_it_fills_the_view() -> void:
	var level := await load_level(CAVE_LEVEL)
	var background := _background(level)
	var scenery := _scenery(level)
	var expected := {
		Vector2(2600.0, 150.0): "background",
		Vector2(300.0, 150.0): "background",
		Vector2(300.0, -250.0): "layers",
		Vector2(4950.0, -1000.0): "layers",
		Vector2(6000.0, -1920.0): "sky",
		Vector2(-9000.0, 6000.0): "layers",
	}
	for spot: Vector2 in expected:
		await _look_at(level, spot)
		check(_drawn_by(background, scenery) == expected[spot], "at %s the cave is drawn by %s, expected %s" % [spot, _drawn_by(background, scenery), expected[spot]])
	await _look_at(level, Vector2(2600.0, 150.0))
	var view := level.get_viewport().get_canvas_transform().affine_inverse() * level.get_viewport().get_visible_rect()
	check(background.get_global_rect().encloses(view), "the background drawing the cave covers the view")
	check(scenery.material == background.material, "the background draws the very same rock layers")
	await _look_at(level, Vector2(4950.0, -1000.0))
	check((background.material as ShaderMaterial).shader.resource_path == SKY_SHADER, "the sky comes back once it can be seen")


func test_zones_follow_the_exports() -> void:
	var background := load("res://levels/background/background.tscn").instantiate() as Background
	add_child(background)
	await get_tree().process_frame
	check(not background.has_scenery(), "a plain sky made rock layers")

	background.zone_below = 100.0
	check(background.has_scenery(), "a zone below a height made no cave")
	background.zone_rect = Rect2(0.0, -500.0, 300.0, 200.0)
	var scenery_material := (background.get_child(0, true) as Node2D).material as ShaderMaterial
	check(scenery_material.get_shader_parameter("zone_count") == 2, "both zones reach the shader")
	var zones: PackedVector4Array = scenery_material.get_shader_parameter("zones")
	check(zones[1] == Vector4(0.0, -500.0, 300.0, -300.0), "the rectangle zone is passed as its corners (%s)" % zones[1])

	background.map_theme = ThemeFiles.named("cave")
	background.zone_theme = ThemeFiles.named("sky")
	check(scenery_material.get_shader_parameter("cave_outside"), "a cave level with sky zones keeps the cave outside them")
	check(scenery_material.get_shader_parameter("zone_count") == 2, "the sky zones reach the shader")

	background.zone_theme = ThemeFiles.named("cave")
	check(scenery_material.get_shader_parameter("zone_count") == 0, "zones of the same scenery change nothing")

	background.map_theme = ThemeFiles.named("sky")
	background.zone_below = INF
	background.zone_rect = Rect2()
	check(not background.has_scenery(), "the rock layers stay without any zone")
	await get_tree().process_frame
	check(background.get_children(true).is_empty(), "the rock layers were not freed")
	background.queue_free()


func test_backdrop_covers_every_reachable_view() -> void:
	for path in SKY_LEVELS + [CAVE_LEVEL]:
		var level := await load_level(path)
		var reach := _reachable_view(level)
		var background := _background(level)
		check(background.get_global_rect().encloses(reach), "%s sky %s does not cover the reachable view %s" % [path.get_file(), background.get_global_rect(), reach])
		var scenery := _scenery(level)
		if scenery == null:
			continue
		var drawn := scenery.global_transform * RenderingServer.debug_canvas_item_get_rect(scenery.get_canvas_item())
		check(drawn.encloses(reach.grow(1.0e5)), "%s rock layers can be culled (%s)" % [path.get_file(), drawn])
	var code := (load(SCENERY_SHADER) as Shader).code
	check(code.contains("skip_vertex_transform") and code.contains("inverse(SCREEN_MATRIX * CANVAS_MATRIX)"), "the rock layers are not stretched over the whole drawn view")


func test_picture_depends_only_on_where_the_camera_is() -> void:
	var level := await load_level(CAVE_LEVEL)
	var scenery_material := _scenery(level).material as ShaderMaterial
	var before := _uniforms(scenery_material)
	var drawn := _drawn_by(_background(level), _scenery(level))
	var start := player().global_position
	player().teleport(start + Vector2(2600.0, -1300.0))
	await physics_frames(60)
	check(_uniforms(scenery_material) == before, "teleporting changed what the rock layers are given")
	player().teleport(start)
	await physics_frames(60)
	check(_uniforms(scenery_material) == before, "coming back changed what the rock layers are given")
	check(_drawn_by(_background(level), _scenery(level)) == drawn, "coming back draws the cave another way")
	player().die()
	await physics_frames(180)
	check(not player().is_dead, "the player respawned")
	check(_uniforms(scenery_material) == before, "a respawn changed what the rock layers are given")
	check(_drawn_by(_background(level), _scenery(level)) == drawn, "a respawn draws the cave another way")
	check(_scenery_count(get_tree().root) == 1, "a respawn left extra rock layers")
	var time_before: float = scenery_material.get_shader_parameter("scenery_time")

	var again := await load_level(CAVE_LEVEL)
	var fresh := _scenery(again).material as ShaderMaterial
	check(fresh != scenery_material, "the reloaded level has its own rock layers")
	check(_uniforms(fresh) == before, "the reloaded level gives its rock layers something else")
	check(fresh.get_shader_parameter("scenery_time") >= time_before, "the rock layers' clock went back on reload")
	await physics_frames(2)
	check_near(fresh.get_shader_parameter("scenery_time"), Background.get_sky_time(), 0.001, "the rock layers run on the sky clock")


func test_reloading_leaves_no_layers_behind() -> void:
	var level := await load_level(CAVE_LEVEL)
	var old: WeakRef = weakref(_scenery(level))
	await load_level(CAVE_LEVEL)
	level = await load_level(CAVE_LEVEL)
	await physics_frames(5)
	check(old.get_ref() == null, "the old level's rock layers were not freed")
	check(_scenery_count(get_tree().root) == 1, "rock layers left behind (%d in the tree)" % _scenery_count(get_tree().root))
	check(_painter_names(_background(level)) == PackedStringArray(["Layers", "Scenery"]), "the background holds %s, not one set of rock and sky layers" % _painter_names(_background(level)))


func _background_lines(text: String) -> String:
	var lines := PackedStringArray()
	for line in text.split("\n"):
		if line.begins_with("background."):
			lines.append(line)
	return "\n".join(lines)


func test_level_text_sets_the_background_the_scene_has() -> void:
	for n: String in ["05", "06", "07", "08"]:
		var header := _background_lines(FileAccess.get_file_as_string("res://levels/level%s/level%s.txt" % [n, n]))
		var result := LevelBuilder.build("name: T\norigin: 0,0\n%s\nmap:\n######\n#    #\n# S F#\n######\n" % header)
		if not check(result.errors.is_empty() and result.scene != null, "level %s background lines build: %s" % [n, ", ".join(result.errors)]):
			continue
		var built := (result.scene as PackedScene).instantiate()
		var committed := (load("res://levels/level%s/Level%s.tscn" % [n, n]) as PackedScene).instantiate()
		for property: StringName in [&"map_theme", &"zone_theme", &"zone_below", &"zone_rect", &"backdrop_height"]:
			var said: Variant = built.get_node("Background").get(property)
			var has: Variant = committed.get_node("Background").get(property)
			check(said == has, "level%s.txt says %s is %s, Level%s.tscn has %s" % [n, property, said, n, has])
		built.free()
		committed.free()
