extends Node
##   tools/godot.sh res://tests/tools/screenshot.tscn -- <level scene> <output folder> [x,y[,sky seconds]]...


func _ready() -> void:
	var shooter := Shooter.new()
	shooter.name = "Shooter"
	get_tree().root.add_child.call_deferred(shooter)


class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_window().always_on_top = false
		var args := OS.get_cmdline_user_args()
		if args.size() < 2:
			print("usage: res://tests/tools/screenshot.tscn -- <level scene> <output folder> [x,y[,sky seconds]]...")
			get_tree().quit(1)
			return
		_run(args)

	func _run(args: PackedStringArray) -> void:
		var out_dir := args[1]
		DirAccess.make_dir_recursive_absolute(out_dir)
		GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(args[0])))
		await SceneChanger.scene_loaded
		await _frames(40)

		var level := get_tree().current_scene
		var debug_ui := level.get_node_or_null("DebugUi")
		if debug_ui != null:
			debug_ui.set("visible", false)
		await _report_render_time()
		var shots := args.slice(2)
		if shots.is_empty():
			await _save(out_dir.path_join("shot_0.png"))
		else:
			var camera := Camera2D.new()
			camera.zoom = get_viewport().get_camera_2d().zoom
			level.add_child(camera)
			camera.make_current()
			for i in shots.size():
				var parts := shots[i].split(",")
				camera.global_position = Vector2(float(parts[0]), float(parts[1]))
				camera.reset_smoothing()
				camera.reset_physics_interpolation()
				if parts.size() > 2:
					var sky := level.get_node_or_null("Background")
					if sky != null:
						sky.get_script().set("_sky_clock", float(parts[2]))
				await _frames(4)
				await _save(out_dir.path_join("shot_%d.png" % i))
		get_tree().quit()

	func _report_render_time() -> void:
		var viewport_rid := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
		await _frames(20)
		var total := 0.0
		for i in 30:
			await get_tree().process_frame
			total += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
		print("RENDER_MS gpu %.2f at %s" % [total / 30.0, get_viewport().get_visible_rect().size * get_viewport().get_final_transform().get_scale()])

	func _frames(count: int) -> void:
		for i in count:
			await get_tree().process_frame

	func _save(path: String) -> void:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png(path)
		print("SHOT ", path, " ", image.get_size())
