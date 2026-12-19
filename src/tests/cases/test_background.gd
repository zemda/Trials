extends TrialsTest

const SHADER_DIR := "res://assets/shaders/"


func _sky(level: Node) -> ColorRect:
	return level.get_node("Background") as ColorRect


func test_every_shader_compiles() -> void:
	# A shader that fails to compile prints SHADER ERROR, which fails the run, and ends up without uniforms.
	var count := 0
	for file in DirAccess.get_files_at(SHADER_DIR):
		if not file.ends_with(".gdshader"):
			continue
		var shader := load(SHADER_DIR + file) as Shader
		check(shader != null, "%s loads" % file)
		if shader != null and shader.code.contains("uniform "):
			check(shader.get_shader_uniform_list().size() > 0, "%s compiles" % file)
		count += 1
	check(count >= 8, "found the shaders (%d)" % count)


func test_sky_follows_the_camera_and_keeps_its_clock() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var sky := _sky(level)
	var material := sky.material as ShaderMaterial
	check(material != null, "the sky has a shader material")
	check_near(material.get_shader_parameter("parallax_strength"), 0.85, 0.001, "parallax strength")
	check_near(material.get_shader_parameter("aurora_intensity"), 0.576, 0.001, "aurora intensity of level 1")
	check(material.get_shader_parameter("milkyway_style") == 0, "level 1 uses the first look")

	await physics_frames(20)
	var camera := sky.get_viewport().get_camera_2d()
	var center: Vector2 = material.get_shader_parameter("view_center")
	check(center.distance_to(camera.get_screen_center_position()) < 2.0, "the shader knows where the camera is")
	var rect: Vector4 = material.get_shader_parameter("sky_rect")
	check_near(rect.z, sky.size.x, 0.5, "sky rectangle width")
	check_near(rect.x, sky.global_position.x, 0.5, "sky rectangle position")

	var before: float = material.get_shader_parameter("sky_time")
	await physics_frames(30)
	var after: float = material.get_shader_parameter("sky_time")
	check_near(after - before, 0.5, 0.1, "the sky clock runs in real seconds")

	# A restart or a level change must not rewind the sky.
	var second: Node = await load_level("res://levels/level04/Level04.tscn")
	var second_material := _sky(second).material as ShaderMaterial
	check(second_material != material, "every level has its own sky material")
	check(second_material.get_shader_parameter("sky_time") >= after, "the clock carries over to the next level")
	check(second_material.get_shader_parameter("milkyway_style") == 1, "level 4 uses the second look")
	check(second_material.get_shader_parameter("sky_seed") != material.get_shader_parameter("sky_seed"), "levels have different skies")
	check_near(second_material.get_shader_parameter("aurora_speed"), 5.0, 0.001, "aurora speed of level 4")


func test_pinned_layer_scrolls_with_the_stars() -> void:
	var theme := load("res://levels/background/themes/night.tres") as BackgroundTheme
	check(theme.layers[0].pinned_to_sky, "the moon is pinned to the sky")
	var painter := LayerPainter.new()
	add_child(painter)
	for parallax: float in [0.96, 0.85]:
		painter.paint(theme, parallax)
		var rates: PackedVector2Array = painter.shader_material().get_shader_parameter("rates")
		var camera_move := Vector2(500.0, -300.0)
		var sky_shift := camera_move * (1.0 - parallax)
		check((rates[0] * camera_move).distance_to(sky_shift) < 0.001, "the moon moves with the stars at parallax %s" % parallax)
		check(rates[1] != rates[0], "the other layers keep their own rate")
	painter.queue_free()
