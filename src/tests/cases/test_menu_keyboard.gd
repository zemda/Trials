extends TrialsTest

const START_SCENE := preload("res://ui/start_screen/StartScreen.tscn")


func _tap(keycode: Key, shift := false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.shift_pressed = shift
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _wait(frames: int) -> void:
	for frame in frames:
		await get_tree().process_frame


func _focused_in(root: Node) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused != null and root.is_ancestor_of(focused)


func test_start_screen_opens_and_closes_its_screens_with_keys() -> void:
	var start: Node = START_SCENE.instantiate()
	add_child(start)
	await _wait(5)
	var screens := {start.settings_container: 2, start.stats_container: 3, start.level_select: 1}
	for screen: Control in screens:
		start.show_main_menu()
		await _wait(40)
		for step in screens[screen]:
			await _tap(KEY_S)
		await _tap(KEY_ENTER)
		await _wait(30)
		check(screen.visible and _focused_in(screen), "%s did not open with focus" % screen.name)
		await _tap(KEY_ESCAPE)
		await _wait(40)
		check(not screen.visible and start.main_container.visible, "Esc did not return from %s" % screen.name)
	start.queue_free()
