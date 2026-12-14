extends TrialsTest


func test_a_new_game_from_the_menu_counts_again_after_a_skipped_level() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	press("ui_cancel")
	await physics_frames(2)
	release("ui_cancel")
	await SceneChanger.scene_loaded
	if not check(LeaderboardManager.was_skipped(), "skipping a level is not flagged"):
		return
	GameManager.go_to_main_menu()
	await SceneChanger.scene_loaded
	var menu := get_tree().current_scene
	if not check(menu.has_method("_on_new_game_pressed"), "the main menu did not open"):
		return
	menu._on_new_game_pressed()
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == SceneManager.Level01Path, "New Game did not start Level 1")
	check(not LeaderboardManager.was_skipped(), "the new run is still flagged as skipped, so none of its times are kept")
	await physics_frames(30)
