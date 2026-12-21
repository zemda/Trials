extends TrialsTest


func test_a_finished_level_keeps_its_time_deaths_and_the_best_it_had_to_beat() -> void:
	var path := LevelCatalog.first()
	var level := await load_level(path)
	var best_before := GameManager.get_best_time_for_level(path)
	var run_best_before := GameManager.get_best_run_time()
	var record := GameManager.session.record
	player().die()
	await physics_frames(90)
	player().die()
	await physics_frames(90)

	player().velocity = Vector2.ZERO
	player().global_position = level.get_node("LevelDoneArea").global_position
	if not await scene_loaded_within():
		return

	if not check(record.levels.size() == 1, "the run recorded %d levels" % record.levels.size()):
		return
	var result := record.levels[0]
	check(result.path == path, "the result belongs to %s" % result.path)
	check(result.deaths == 2, "the level counted %d deaths" % result.deaths)
	check(result.time > 1.0, "the level time is %.2f" % result.time)
	check(result.best_before == best_before, "the best before the run was %.2f, recorded %.2f" % [best_before, result.best_before])
	check(record.run_best_before == run_best_before, "the run best before was %.2f, recorded %.2f" % [run_best_before, record.run_best_before])
	check_near(record.run_time, result.time, 0.001, "the run time so far is the one level")
	check(record.deaths() == 2, "the run counted %d deaths" % record.deaths())
	check(GameManager.session.restarted().record.levels.is_empty(), "a restarted run starts a clean record")
	await physics_frames(10)
