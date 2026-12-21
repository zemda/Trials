extends TrialsTest


func test_opening_the_pause_settings_puts_keyboard_focus_in_them() -> void:
	await load_level(LevelCatalog.first())
	var pause_screen := get_tree().get_first_node_in_group("pause_screen")
	var settings: Control = pause_screen.get_node("SettingsScreen")
	GameManager.pause_game()
	for frame in 30:
		await get_tree().process_frame
	pause_screen._on_settings_pressed()
	await get_tree().process_frame
	var focused := get_viewport().gui_get_focus_owner()
	check(focused != null and settings.is_ancestor_of(focused), "opening the pause settings left the keyboard focus on %s" % focused)
	GameManager.resume_game()
	await physics_frames(10)
