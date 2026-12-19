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


func test_a_level_is_the_current_scene_when_it_gets_ready() -> void:
	await load_level(LevelCatalog.first())
	var seen: Array[bool] = []
	var watch := func(node: Node) -> void:
		if node is LevelManager:
			node.ready.connect(func() -> void: seen.append(get_tree().current_scene == node), CONNECT_ONE_SHOT)
	get_tree().node_added.connect(watch)
	await load_level(LevelCatalog.levels[1].path)
	get_tree().node_added.disconnect(watch)
	check(seen == [true], "the level was not the current scene in its _ready (%s)" % [seen])


func test_the_end_screen_keeps_the_finished_run_time() -> void:
	await load_level(LevelCatalog.first())
	GameManager.session.mark_unranked("test")
	var run_time := GameManager.get_current_run_time()
	GameManager.complete_game()
	await SceneChanger.scene_loaded
	check(get_tree().current_scene is EndScreen, "the run did not end on the end screen")
	check(run_time > 0.0 and GameManager.get_current_run_time() == run_time,
			"the end screen reads a run time of %.2f, the run took %.2f" % [GameManager.get_current_run_time(), run_time])


func test_lifting_the_cover_during_a_pause_keeps_the_clock_stopped() -> void:
	await load_level(LevelCatalog.first())
	GameManager.pause_game()
	GameManager.show_loading_screen(false)
	GameManager.hide_loading_screen()
	var before := GameManager.get_level_time()
	await physics_frames(30)
	check(GameManager.get_level_time() == before, "the clock ran %.2f s during the pause" % (GameManager.get_level_time() - before))
	GameManager.resume_game()
	await physics_frames(10)
	check(GameManager.get_level_time() > before, "the clock did not run again after the pause")


func test_the_main_menu_is_left_without_a_player() -> void:
	await load_level(LevelCatalog.first())
	GameManager.go_to_main_menu()
	await SceneChanger.scene_loaded
	await physics_frames(5)
	check(not GameManager.has_player(), "a player is left over on the main menu")
	GameManager.remove_player_from_level()
	GameManager.disable_player_input()
	GameManager.enable_player_input()
	await get_tree().process_frame
	check(not GameManager.has_player(), "a player call on the menu made a new player")
