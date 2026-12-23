extends TrialsTest

const PROGRESS_FILE := "user://test_progress.cfg"

var _sent: Array[String] = []


func _record(board: String, _time: float) -> void:
	_sent.append(board)


func _listen() -> void:
	_sent.clear()
	LeaderboardManager.entry_submitted.connect(_record)


func _stop_listening() -> void:
	await get_tree().process_frame
	LeaderboardManager.entry_submitted.disconnect(_record)


func _open_menu() -> Node:
	await load_level(LevelCatalog.first())
	GameManager.go_to_main_menu()
	if not await scene_loaded_within():
		return null
	await get_tree().process_frame
	return get_tree().current_scene


func _walk_into_exit() -> void:
	await physics_frames(10)
	player().velocity = Vector2.ZERO
	_leave_scene()
	if not await scene_loaded_within():
		return


# an act is left through the threshold that leads on, a jaw is closed by its signal
func _leave_scene() -> void:
	for node: Node in get_tree().get_nodes_in_group("level_exit"):
		if node is Jaw:
			(node as Jaw).area_level_completed.emit()
			return
		if node is Threshold and (node as Threshold).way_out == Vector2.ZERO:
			# some are not walked into, a house hands him over
			(node as Threshold).take()
			return
	var exit := get_tree().current_scene.find_child("LevelDoneArea", true, false) as Node2D
	# one stands shut behind a veil of stone
	exit.process_mode = Node.PROCESS_MODE_INHERIT
	player().global_position = exit.global_position


func _unranked_tag() -> Label:
	return get_tree().current_scene.get_node("Timer/TimerUi/Right/UnrankedLabel")


func _forget_ghosts() -> void:
	for level in LevelCatalog.levels:
		DirAccess.remove_absolute(SavedGhost.path_for(level.path))


func test_new_game_is_one_ranked_run_through_the_catalog_to_the_end_screen() -> void:
	await _open_menu()
	GameManager.reset_best_times()
	forget_progress()
	_listen()
	await tap_key(KEY_ENTER)
	if not await scene_loaded_within():
		return
	check(GameManager.session.mode == RunSession.Mode.FULL_RUN and GameManager.session.is_ranked(),
			"New Game started %s" % GameManager.session)
	await physics_frames(2)
	check(not _unranked_tag().visible, "a ranked run shows the unranked tag")
	var expected: Array[String] = []
	for scene in LevelCatalog.scenes():
		if not check(get_tree().current_scene.scene_file_path == scene,
				"the run is in %s, not %s" % [get_tree().current_scene.scene_file_path, scene]):
			await _stop_listening()
			return
		await _walk_into_exit()
	for level in LevelCatalog.levels:
		expected.append(level.board)
	expected.append(LeaderboardManager.TOTAL_LEADERBOARD)
	expected.append(LeaderboardManager.GAME_COMPLETION_LEADERBOARD)
	await _stop_listening()
	check(get_tree().current_scene is EndScreen, "the run did not end on the end screen")
	check(_sent == expected, "the run sent %s, expected %s" % [_sent, expected])
	check(LevelCatalog.levels.all(func(level: LevelInfo) -> bool: return GameManager.progress.has_reached(level.path)),
			"the run did not unlock every level it reached")
	check(LeaderboardManager.get_all_leaderboards().size() == LevelCatalog.levels.size() + 2, "a board is missing for some level")
	_forget_ghosts()


func test_the_level_select_plays_one_ranked_level_and_comes_back() -> void:
	var menu := await _open_menu()
	if menu == null:
		return
	GameManager.reset_best_times()
	var second := LevelCatalog.levels[1]
	_listen()
	await tap_key(KEY_DOWN)
	await tap_key(KEY_ENTER)
	var select: Control = menu.get_node("Control/LevelSelect")
	check(select.visible, "Level Select did not open the list")
	await tap_key(KEY_DOWN)
	await tap_key(KEY_ENTER)
	if not await scene_loaded_within():
		return
	if not check(get_tree().current_scene.scene_file_path == second.path, "the select started %s" % get_tree().current_scene.scene_file_path):
		await _stop_listening()
		return
	var run := GameManager.session
	check(run.mode == RunSession.Mode.SINGLE_LEVEL and run.is_ranked() and not run.ranks_run_time(),
			"the select started %s" % run)

	await _walk_into_exit()
	await _stop_listening()
	check(_sent.size() == 1 and _sent[0] == second.board, "a single level sent %s" % [_sent])
	check(GameManager.get_best_time_for_level(second.path) > 0.0, "the level time was not kept")
	menu = get_tree().current_scene
	check(menu.has_method("show_level_select") and menu.get_node("Control/LevelSelect").visible,
			"finishing the level did not return to the level select")
	_forget_ghosts()


func test_a_level_started_on_its_own_is_an_unranked_editor_run_that_still_plays() -> void:
	var path := LevelCatalog.first()
	GameManager.delete_player()
	get_tree().change_scene_to_file(path)
	for frame in 10:
		await get_tree().process_frame
	await physics_frames(30)
	var level := get_tree().current_scene
	if not check(level != null and level.scene_file_path == path, "the level did not start"):
		return
	var run := GameManager.session
	check(run.mode == RunSession.Mode.EDITOR and run.unranked_reason() == RunSession.EDITOR_REASON,
			"a level started on its own is %s" % run)
	check(_unranked_tag().visible and _unranked_tag().text.contains(RunSession.EDITOR_REASON), "the unranked tag is missing")

	var start_x := player().global_position.x
	press(&"move_right")
	await physics_frames(20)
	await release_inputs()
	check(player().global_position.x > start_x + 20.0, "the player cannot run (moved %.1f px)" % (player().global_position.x - start_x))

	var best_before := GameManager.get_best_time_for_level(path)
	_listen()
	await _walk_into_exit()
	await _stop_listening()
	check(get_tree().current_scene.scene_file_path == LevelCatalog.next_after(path), "finishing went to %s" % get_tree().current_scene.scene_file_path)
	check(_sent.is_empty(), "an editor run sent %s" % [_sent])
	check(GameManager.get_best_time_for_level(path) == best_before, "an editor run saved a best time")
	await physics_frames(10)


func test_a_level_unlocks_once_a_full_run_reached_it() -> void:
	DirAccess.remove_absolute(PROGRESS_FILE)
	var progress := LevelProgress.new(PROGRESS_FILE)
	var second := LevelCatalog.levels[1].path
	check(progress.is_unlocked(LevelCatalog.first()), "the first level is locked")
	check(not progress.is_unlocked(second), "a level nobody reached is open")
	progress.mark_reached(second)
	check(LevelProgress.new(PROGRESS_FILE).is_unlocked(second), "a reached level is not unlocked after a reload")
	DirAccess.remove_absolute(PROGRESS_FILE)
