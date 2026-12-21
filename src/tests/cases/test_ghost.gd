extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const LEVEL8 := "res://levels/level08/Level08.tscn"


func _reset_state() -> void:
	GameOptions.set_ghost_enabled(true)
	GameManager.reset_best_times()
	DirAccess.remove_absolute(GhostRun.path_for_level(LEVEL))
	DirAccess.remove_absolute(GhostRun.path_for_level(LEVEL8))


func _manager() -> LevelManager:
	for node in get_tree().get_nodes_in_group("level_manager"):
		if node is LevelManager and node.is_inside_tree():
			return node
	return null


func _make_run(count: int, level_time: float) -> GhostRun:
	var run := GhostRun.new()
	for i in count:
		var t := float(i) / 30.0
		run.add_sample(t, Vector2(i * 3.5, -i * 0.25), "run" if i % 2 == 0 else "jump", i % 3 == 0, i % 5 != 0, i)
	run.level_time = level_time
	return run


func test_format_round_trip() -> void:
	var run := _make_run(200, 6.5)
	var loaded := GhostRun.from_bytes(run.to_bytes())
	if not check(loaded != null, "round trip returned null"):
		return
	check(loaded.sample_count() == 200, "sample count changed")
	check_near(loaded.level_time, 6.5, 0.0001, "level time changed")
	for i in [0, 1, 77, 199]:
		check_near(loaded.times[i], run.times[i], 0.0001, "time %d" % i)
		check_near(loaded.positions[i].x, run.positions[i].x, 0.01, "x %d" % i)
		check_near(loaded.positions[i].y, run.positions[i].y, 0.01, "y %d" % i)
		check(loaded.anim_at(i) == run.anim_at(i), "anim %d" % i)
		check(loaded.flip_at(i) == run.flip_at(i), "flip %d" % i)
		check(loaded.visible_at(i) == run.visible_at(i), "visible %d" % i)
		check(loaded.rig_state_at(i) == run.rig_state_at(i), "rig state %d" % i)
	metric("ghost_bytes_per_minute", _make_run(1800, 60.0).to_bytes().size())


func test_recording_matches_player_path() -> void:
	_reset_state()
	await load_level(LEVEL)
	var recorder := _manager().get_ghost_recorder()
	if not check(recorder != null, "level has no ghost recorder"):
		return
	var before := recorder.run.sample_count()
	var t_before := GameManager.get_level_time()
	press(&"move_right")
	await physics_frames(120)
	release_inputs()
	var run := recorder.run
	var count := run.sample_count()
	var elapsed := GameManager.get_level_time() - t_before
	var expected := elapsed * GhostRecorder.SAMPLE_RATE
	check(elapsed > 0.5 and absf((count - before) - expected) <= 3.0, "expected ~%.1f samples in %.2f s of level time, got %d" % [expected, elapsed, count - before])
	for i in range(1, count):
		if run.times[i] <= run.times[i - 1]:
			check(false, "times not increasing at %d" % i)
			break
	var last := run.positions[count - 1]
	check(last.distance_to(player().global_position) < 25.0, "last sample %s far from player %s" % [last, player().global_position])
	check(run.positions[count - 1].distance_to(run.positions[before]) > 20.0, "path did not move")
	_reset_state()
