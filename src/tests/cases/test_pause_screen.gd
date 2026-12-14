extends TrialsTest


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func test_keys_in_the_pause_settings_do_not_press_the_hidden_pause_buttons() -> void:
	await load_level(SceneManager.Level01Path)
	var level := get_tree().current_scene
	var pause_screen := get_tree().get_first_node_in_group("pause_screen")
	var settings: Control = pause_screen.get_node("SettingsScreen")
	GameManager._pause_game()
	for frame in 30:
		await get_tree().process_frame
	pause_screen._on_settings_pressed()
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	for frame in 10:
		await get_tree().process_frame
	check(get_tree().current_scene == level and not GameManager._is_loading, "Down, Down, Enter in the pause settings restarted the level")
	check(get_tree().paused, "keys in the pause settings resumed the game")
	check(settings.visible, "keys in the pause settings closed them")
	GameManager.resume_game()
	if GameManager._is_loading:
		await SceneChanger.scene_loaded
	await physics_frames(10)


func test_opening_the_pause_settings_puts_keyboard_focus_in_them() -> void:
	await load_level(SceneManager.Level01Path)
	var pause_screen := get_tree().get_first_node_in_group("pause_screen")
	var settings: Control = pause_screen.get_node("SettingsScreen")
	GameManager._pause_game()
	for frame in 30:
		await get_tree().process_frame
	pause_screen._on_settings_pressed()
	await get_tree().process_frame
	var focused := get_viewport().gui_get_focus_owner()
	check(focused != null and settings.is_ancestor_of(focused), "opening the pause settings left the keyboard focus on %s" % focused)
	GameManager.resume_game()
	await physics_frames(10)
