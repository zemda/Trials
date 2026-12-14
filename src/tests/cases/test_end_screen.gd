extends TrialsTest


func _key(pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_K
	event.physical_keycode = KEY_K
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	await get_tree().process_frame


func test_mashing_keys_on_the_end_screen_restarts_once() -> void:
	await load_level("res://levels/level05/Level05.tscn")
	LeaderboardManager.set_skip_detection(true)
	GameManager.complete_game()
	await SceneChanger.scene_loaded
	var end_screen := get_tree().current_scene
	if not check(end_screen is EndScreen, "the run did not end on the end screen"):
		return
	for frame in 30:
		if end_screen.can_restart:
			break
		await get_tree().process_frame
	await _key(true)
	check(not end_screen.can_restart, "the end screen still takes keys after the restart began")
	await _key(true, true)
	await _key(false)
	await _key(true)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == SceneManager.Level01Path,
			"the restart went to %s" % get_tree().current_scene.scene_file_path)
	check(is_instance_valid(player()) and player().is_inside_tree(), "the restarted run has no player")
	await physics_frames(30)
