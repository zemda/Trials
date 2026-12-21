extends TrialsTest

const MISSING_LEVEL := "res://levels/missing/Missing.tscn"


func _settle(frames: int) -> void:
	for frame in frames:
		if not GameManager.is_loading():
			return
		await get_tree().process_frame


func test_a_scene_that_fails_to_load_returns_to_the_menu() -> void:
	await load_level(LevelCatalog.first())
	GameManager.load_level(MISSING_LEVEL)
	await _settle(600)
	check(not GameManager.is_loading(), "a failed load left the game loading")
	check(get_tree().current_scene.scene_file_path == SceneManager.StartScreenPath,
			"a failed load left the game in %s" % get_tree().current_scene.scene_file_path)


func test_the_main_menu_is_left_without_a_player() -> void:
	await load_level(LevelCatalog.first())
	GameManager.go_to_main_menu()
	if not await scene_loaded_within():
		return
	await physics_frames(5)
	check(not GameManager.has_player(), "a player is left over on the main menu")
	GameManager.remove_player_from_level()
	GameManager.disable_player_input()
	GameManager.enable_player_input()
	await get_tree().process_frame
	check(not GameManager.has_player(), "a player call on the menu made a new player")
