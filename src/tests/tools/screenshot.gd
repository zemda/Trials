extends Node
##   tools/shot.sh wraps this
##   tools/godot.sh res://tests/tools/screenshot.tscn -- <level scene> <output folder> [sheet] [x,y[,sky seconds][@player x,player y] | guide:<count>[:<guide file>]]...


func _ready() -> void:
	var shooter := Shooter.new()
	shooter.name = "Shooter"
	get_tree().root.add_child.call_deferred(shooter)


class Shooter extends Node:
	## long enough for the foreground pieces to fade back in
	const SETTLE_TIME := 2.0
	const SHEET_CELL_WIDTH := 800
	const SHEET_GAP := 4

	var _saved: Array[Image] = []

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_window().always_on_top = false
		var args := OS.get_cmdline_user_args()
		if args.size() < 2:
			print("usage: res://tests/tools/screenshot.tscn -- <level scene> <output folder> [sheet] [x,y[,sky seconds][@player x,player y] | guide:<count>[:<guide file>]]...")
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
		# a placed player must not finish the level
		for area in level.find_children("*", "Area2D", true, false):
			if area is LevelDoneArea:
				area.monitoring = false
		var sheet := args.slice(2).has("sheet")
		var shots := _shot_specs(args)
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
		if sheet:
			_save_sheet(out_dir.path_join("sheet.png"))
		get_tree().quit()

	func _shot_specs(args: PackedStringArray) -> PackedStringArray:
		var shots := PackedStringArray()
		for arg in args.slice(2):
			if arg.begins_with("guide:"):
				var parts := arg.split(":", true, 2)
				shots.append_array(_guide_shots(parts[2] if parts.size() > 2 else Guide.path_for(args[0]), int(parts[1])))
			elif arg != "sheet":
				shots.append(arg)
		return shots

	## spread evenly over the recorded time, the player stands where the guide had it
	func _guide_shots(path: String, count: int) -> PackedStringArray:
		var shots := PackedStringArray()
		var guide := load(path) as Guide if ResourceLoader.exists(path) else null
		if guide == null:
			push_error("no guide at " + path)
			get_tree().quit(1)
			return shots
		var points := PackedVector2Array()
		for leg in guide.legs:
			for i in leg.player().size():
				points.append(leg.player().place_at(i))
		for i in count:
			var at := points[roundi(float(i) * (points.size() - 1) / maxi(count - 1, 1))]
			shots.append("%d,%d@%d,%d" % [at.x, at.y, at.x, at.y])
		return shots

	func _save_sheet(path: String) -> void:
		var columns := ceili(sqrt(_saved.size()))
		var cell := Vector2i(SHEET_CELL_WIDTH, SHEET_CELL_WIDTH * _saved[0].get_height() / _saved[0].get_width())
		var step := cell + Vector2i(SHEET_GAP, SHEET_GAP)
		var sheet := Image.create(columns * step.x, ceili(float(_saved.size()) / columns) * step.y, false, Image.FORMAT_RGBA8)
		sheet.fill(Color.GRAY)
		for i in _saved.size():
			_saved[i].convert(Image.FORMAT_RGBA8)
			_saved[i].resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(_saved[i], Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * step)
		sheet.save_png(path)
		print("SHEET ", path, " ", sheet.get_size())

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
		_saved.append(image)
		print("SHOT ", path, " ", image.get_size(), " centre ", get_viewport().get_camera_2d().get_screen_center_position())
