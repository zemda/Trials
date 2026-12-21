extends Node
##   tools/godot.sh res://tests/tools/replay_shot.tscn -- <level scene> <node class> <output folder> <tick> [tick]...
## records the level, then shows only the replay copies of the first node of the class at the given ticks


func _ready() -> void:
	var shooter := Shooter.new()
	get_tree().root.add_child.call_deferred(shooter)


class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_window().always_on_top = false
		_run(OS.get_cmdline_user_args())

	func _run(args: PackedStringArray) -> void:
		GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(args[0])))
		await SceneChanger.scene_loaded
		await _frames(120)
		var level := get_tree().current_scene
		var focus := level.find_children("*", args[1], true, false)[0] as Node2D
		var recorder := WorldTrackRecorder.new()
		recorder.setup(level)
		for i in int(args[args.size() - 1]) + 1:
			await get_tree().physics_frame
			recorder.sample()
		var playback := GhostWorldPlayback.new()
		playback.setup(recorder.finish(), level, GameManager.get_player())
		for node in level.find_children("*", args[1], true, false):
			node.visible = false
		var camera := get_viewport().get_camera_2d()
		camera.top_level = true
		camera.position_smoothing_enabled = false
		camera.global_position = focus.global_position
		camera.reset_physics_interpolation()
		var debug_ui := level.get_node_or_null("DebugUi")
		if debug_ui != null:
			debug_ui.visible = false
		var frames: Array[Image] = []
		for i in range(3, args.size()):
			var tick := int(args[i])
			playback.apply(tick, tick, 0.0)
			await _frames(6)
			RenderingServer.force_draw()
			var shot := get_viewport().get_texture().get_image()
			shot.save_png(args[2].path_join("tick_%d.png" % tick))
			var size := shot.get_size()
			frames.append(shot.get_region(Rect2i(size / 2 - Vector2i(450, 300), Vector2i(900, 600))))
		var sheet := Image.create(frames.size() * 910, 600, false, Image.FORMAT_RGBA8)
		for i in frames.size():
			sheet.blit_rect(frames[i], Rect2i(0, 0, 900, 600), Vector2i(i * 910, 0))
		sheet.save_png(args[2].path_join("sheet.png"))
		get_tree().quit()

	func _frames(count: int) -> void:
		for i in count:
			await get_tree().process_frame
