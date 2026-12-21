extends Node
##   tools/godot.sh res://tests/tools/end_screen_shot.tscn -- <output folder> <full|single|editor|long|longend|reward> <seconds> [seconds ...]


func _ready() -> void:
	var shooter := Shooter.new()
	shooter.name = "Shooter"
	get_tree().root.add_child.call_deferred(shooter)


class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_window().always_on_top = false
		var args := OS.get_cmdline_user_args()
		if args.size() < 3:
			print("usage: res://tests/tools/end_screen_shot.tscn -- <output folder> <full|single|editor|long|longend|reward> <seconds>...")
			get_tree().quit(1)
			return
		_run(args)

	func _run(args: PackedStringArray) -> void:
		var out_dir := args[0]
		DirAccess.make_dir_recursive_absolute(out_dir)
		var session: RunSession = EndScreenFixture.single_level() if args[1] == "single" \
				else EndScreenFixture.editor_run() if args[1] == "editor" \
				else EndScreenFixture.long_run(20) if args[1] in ["long", "longend"] \
				else EndScreenFixture.full_run()
		var screen := await EndScreenFixture.open(get_tree(), session)
		await _frames(40)
		var staging: AnimationPlayer = screen.get_node("%Staging")
		var sunrise: AnimationPlayer = screen.get_node("Vignette/Sunrise")
		var clock := 0.0
		var shots := args.slice(2)
		for i in shots.size():
			var at := float(shots[i])
			if staging.is_playing():
				staging.advance(at - clock)
			sunrise.seek(at, true)
			clock = at
			if args[1] == "reward" and i == shots.size() - 1:
				screen.get_node("Vignette").chest.pressed.emit()
				staging.advance(2.6)
			if args[1] == "longend":
				var scroll: ScrollContainer = screen.get_node("%RowsScroll")
				scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await _frames(6)
			await _save(out_dir.path_join("end_%s_%d.png" % [args[1], i]))
		get_tree().quit()

	func _frames(count: int) -> void:
		for i in count:
			await get_tree().process_frame

	func _save(path: String) -> void:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png(path)
		print("SHOT ", path, " ", image.get_size())
