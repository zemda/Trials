extends TrialsTest

const SETTINGS_SCENE := preload("res://ui/settings_screen/SettingsScreen.tscn")
const CONFIG_PATH := "user://settings.cfg"
const AUDIO_PATH := "VBoxContainer/TabContainer/Audio/Audio/"
const VIDEO_PATH := "VBoxContainer/TabContainer/Video/Video/"


func test_pause_menu_settings_show_what_the_main_menu_saved() -> void:
	var saved_before := FileAccess.get_file_as_string(CONFIG_PATH) if FileAccess.file_exists(CONFIG_PATH) else ""
	var pause_settings: Control = get_tree().get_first_node_in_group("pause_screen").get_node("SettingsScreen")
	var menu_settings: Control = SETTINGS_SCENE.instantiate()
	add_child(menu_settings)
	await get_tree().process_frame

	var music: float = GameOptions.volume("Music")
	var quieter := 0.1 if music > 0.2 else 0.4
	menu_settings.get_node(AUDIO_PATH + "MusicSlider").value = quieter * 100.0
	var menu_ghost: CheckButton = menu_settings.get_node(VIDEO_PATH + "GhostButton")
	menu_ghost.button_pressed = not menu_ghost.button_pressed
	var ghost := menu_ghost.button_pressed
	menu_settings._on_apply_pressed()
	var music_bus := AudioServer.get_bus_index("Music")

	pause_settings.show_settings()
	check(is_equal_approx(pause_settings.get_node(AUDIO_PATH + "MusicSlider").value, quieter * 100.0),
			"the pause menu shows music at %d%%, the main menu saved %d%%" % [pause_settings.get_node(AUDIO_PATH + "MusicSlider").value, quieter * 100.0])
	check(is_equal_approx(AudioServer.get_bus_volume_db(music_bus), linear_to_db(quieter)),
			"opening the pause menu settings put the music volume back to %.1f dB" % AudioServer.get_bus_volume_db(music_bus))
	check(pause_settings.get_node(VIDEO_PATH + "GhostButton").button_pressed == ghost, "the pause menu shows the ghost switch as it was before the main menu changed it")

	await pause_settings.hide_settings()
	menu_settings.queue_free()
	if saved_before == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONFIG_PATH))
	else:
		var file := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
		file.store_string(saved_before)
		file.close()
	GameOptions.reload()
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(music))
