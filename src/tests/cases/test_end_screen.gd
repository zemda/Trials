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
	GameManager.session.mark_unranked("test")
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
	check(get_tree().current_scene.scene_file_path == "res://levels/level05/Level05.tscn",
			"the restart went to %s" % get_tree().current_scene.scene_file_path)
	check(is_instance_valid(player()) and player().is_inside_tree(), "the restarted run has no player")
	await physics_frames(30)


func test_a_level_loaded_after_the_end_screen_gets_a_fresh_player() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	GameManager.session.mark_unranked("test")
	GameManager.complete_game()
	await SceneChanger.scene_loaded
	if not check(get_tree().current_scene is EndScreen, "the run did not end on the end screen"):
		return
	for frame in 20:
		await get_tree().process_frame

	await load_level("res://levels/level01/Level01.tscn")
	check(is_zero_approx(player().rotation), "the player is upright (rotation %.2f)" % player().rotation)
	check(player().z_index == 0, "the player is back on its own layer (z %d)" % player().z_index)
	check(player().physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_INHERIT, "the player is interpolated again")
	var start_x := player().global_position.x
	press(&"move_right")
	await physics_frames(20)
	release_inputs()
	check(player().global_position.x > start_x + 20.0, "the player can run (moved %.1f px)" % (player().global_position.x - start_x))
