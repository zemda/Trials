extends Node
##   tools/godot.sh res://tests/tools/screenshot.tscn -- <level scene> <output folder> [x,y[,sky seconds][@player x,player y]]...


func _ready() -> void:
	var shooter := Shooter.new()
	shooter.name = "Shooter"
	get_tree().root.add_child.call_deferred(shooter)


class Shooter extends Node:
	## long enough for the foreground pieces to fade back in
	const SETTLE_TIME := 2.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_window().always_on_top = false
		var args := OS.get_cmdline_user_args()
		if args.size() < 2:
			print("usage: res://tests/tools/screenshot.tscn -- <level scene> <output folder> [x,y[,sky seconds][@player x,player y]]...")
			get_tree().quit(1)
			return
		_run(args)

	func _run(args: PackedStringArray) -> void:
		var out_dir := args[1]
		DirAccess.make_dir_recursive_absolute(out_dir)
		GameOptions.set_depth_quality(DepthQuality.FULL)
		GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(args[0])))
		await SceneChanger.scene_loaded
		await _frames(240)

		var level := get_tree().current_scene
		await _wait_for_dressing(level as LevelManager)
		var debug_ui := level.get_node_or_null("DebugUi")
		if debug_ui != null:
			debug_ui.set("visible", false)
		var shots := args.slice(2)
		if shots.is_empty():
			await _report_render_time()
			await _save(out_dir.path_join("shot_0.png"))
		else:
			var camera := get_viewport().get_camera_2d()
			camera.top_level = true
			camera.position_smoothing_enabled = false
			camera.drag_horizontal_enabled = false
			camera.drag_vertical_enabled = false
			for i in shots.size():
				var spec := shots[i].split("@")
				var parts := spec[0].split(",")
				if spec.size() > 1:
					_place_player(spec[1].split(","))
				camera.global_position = Vector2(float(parts[0]), float(parts[1]))
				camera.reset_physics_interpolation()
				if parts.size() > 2:
					var sky := level.get_node_or_null("Background")
					if sky != null:
						sky.get_script().set("_sky_clock", float(parts[2]))
				await get_tree().create_timer(SETTLE_TIME).timeout
				await _report_render_time()
				await _save(out_dir.path_join("shot_%d.png" % i))
		get_tree().quit()

	func _place_player(at: PackedStringArray) -> void:
		var player := GameManager.get_player()
		player.set_untouchable(true)
		player.set_physics_process(false)
		player.velocity = Vector2.ZERO
		player.teleport(Vector2(float(at[0]), float(at[1])))

	func _report_render_time() -> void:
		var viewport_rid := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
		var vsync := DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await _frames(20)
		var gpu := 0.0
		var started := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
		var frame := (Time.get_ticks_usec() - started) / 30000.0
		DisplayServer.window_set_vsync_mode(vsync)
		print("RENDER_MS gpu %.2f frame %.2f at %s" % [gpu / 30.0, frame, get_viewport().get_visible_rect().size * get_viewport().get_final_transform().get_scale()])

	func _wait_for_dressing(level: LevelManager) -> void:
		var depth := level.depth() if level != null else null
		if depth == null:
			return
		while depth.find_children("*", "DepthLayer", true, false).any(func(layer: DepthLayer) -> bool: return not layer.visible):
			await get_tree().process_frame
		await get_tree().create_timer(DepthDressing.REVEAL_TIME).timeout

	func _frames(count: int) -> void:
		for i in count:
			await get_tree().process_frame

	func _save(path: String) -> void:
		RenderingServer.force_draw()
		var image := get_viewport().get_texture().get_image()
		image.save_png(path)
		print("SHOT ", path, " ", image.get_size(), " centre ", get_viewport().get_camera_2d().get_screen_center_position())
