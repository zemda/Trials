extends TrialsTest
## a new game from the start screen to the end screen through the real exits, every level played by its route
## TRIALS_SKIP_E2E=1 leaves it out of a run

const SKIP := "TRIALS_SKIP_E2E"


func _tap(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _first_routed_from(index: int) -> String:
	for level in LevelCatalog.levels.slice(index):
		if ResourceLoader.exists(LevelRoute.path_for(level.path)):
			return level.path
	return ""


func test_a_new_game_plays_through_to_the_end_screen() -> void:
	if OS.has_environment(SKIP):
		print("SKIP test_end_to_end: %s is set" % SKIP)
		return
	session.watchdog_frames = 240000
	await load_level(LevelCatalog.first())
	GameManager.reset_best_times()
	GameManager.go_to_main_menu()
	if not await scene_loaded_within():
		return
	await physics_frames(30)
	await _tap("ui_accept")
	if not await scene_loaded_within():
		return
	if not check(get_tree().current_scene.scene_file_path == LevelCatalog.first() and GameManager.session.is_ranked(), "New Game starts a ranked run on the first level"):
		return
	await physics_frames(30)
	var started := Engine.get_physics_frames()
	var played := 0
	var skipped: Array[String] = []
	var scene := get_tree().current_scene
	while not scene is EndScreen:
		var path := scene.scene_file_path
		var title := LevelCatalog.find(path).title
		var route := LevelRoute.for_level(path)
		var cleared := false
		if route == null:
			skipped.append(title)
			push_warning("END TO END: no route for %s, the run does not cover the whole game" % title)
		else:
			add_child(route)
			await route.enter(scene)
			cleared = await route.play()
			route.forget_ghost()
			route.queue_free()
			check(cleared, "%s is cleared: %s" % [title, route.failure])
			check(not cleared or GameManager.get_best_time_for_level(path) > 0.0, "%s time was recorded" % title)
			check(GameManager.session.is_ranked(), "the run is still ranked after %s" % title)
		if cleared:
			played += 1
			scene = get_tree().current_scene
			await physics_frames(30)
			continue
		var next := _first_routed_from(LevelCatalog.index_of(path) + 1)
		if next == "":
			check(false, "the run reaches the end screen, stuck in %s" % title)
			break
		for level in LevelCatalog.levels.slice(LevelCatalog.index_of(path) + 1, LevelCatalog.index_of(next)):
			skipped.append(level.title)
		push_warning("END TO END: jumping from %s to %s" % [title, next])
		scene = await load_level(next)
	if not skipped.is_empty():
		print("END TO END: INCOMPLETE, levels without a route were jumped over: %s" % ", ".join(skipped))
	metric("levels_played", played)
	metric("levels_without_a_route", skipped.size())
	metric("frames", Engine.get_physics_frames() - started)
	GameManager.reset_best_times()
