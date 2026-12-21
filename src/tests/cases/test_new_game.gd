extends TrialsTest


func test_a_debug_skip_unranks_the_run_until_a_new_game() -> void:
	await load_level(LevelCatalog.first())
	var sent: Array[String] = []
	var record := func(board: String, _time: float) -> void: sent.append(board)
	LeaderboardManager.entry_submitted.connect(record)

	press("ui_cancel")
	await physics_frames(2)
	release("ui_cancel")
	if not await scene_loaded_within():
		return
	var second := LevelCatalog.levels[1].path
	check(get_tree().current_scene.scene_file_path == second, "the skip went to %s" % get_tree().current_scene.scene_file_path)
	if not check(GameManager.session.unranked_reason() == DebugTools.LEVEL_SKIP, "the skip left the run %s" % GameManager.session):
		LeaderboardManager.entry_submitted.disconnect(record)
		return

	var best_before := GameManager.get_best_time_for_level(second)
	await physics_frames(10)
	player().velocity = Vector2.ZERO
	player().global_position = get_tree().current_scene.get_node("LevelDoneArea").global_position
	if not await scene_loaded_within():
		return
	await get_tree().process_frame
	LeaderboardManager.entry_submitted.disconnect(record)
	check(sent.is_empty(), "the unranked run sent %s" % [sent])
	check(GameManager.get_best_time_for_level(second) == best_before, "the unranked run saved a best time")

	GameManager.go_to_main_menu()
	if not await scene_loaded_within():
		return
	var menu := get_tree().current_scene
	if not check(menu.has_method("_on_new_game_pressed"), "the main menu did not open"):
		return
	menu._on_new_game_pressed()
	if not await scene_loaded_within():
		return
	check(get_tree().current_scene.scene_file_path == LevelCatalog.first(), "New Game did not start the first level")
	check(GameManager.session.mode == RunSession.Mode.FULL_RUN and GameManager.session.is_ranked(),
			"the new game is %s, not a ranked full run" % GameManager.session)
	await physics_frames(30)
