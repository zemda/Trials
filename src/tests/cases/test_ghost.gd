extends TrialsTest
## Best-run ghost: recording, file format, best-only saving, playback and the
## on/off setting. Level01 is used because it has a next level, so completing it
## does not open the end screen.

const LEVEL := "res://levels/level01/Level01.tscn"


func _reset_state() -> void:
	LeaderboardManager.clear_skip_detection()
	GameOptions.set_ghost_enabled(true)
	GameManager._config.set_value("level_times", LEVEL, 0.0)
	GameManager.save_times()
	DirAccess.remove_absolute(GhostRun.path_for_level(LEVEL))


func _manager() -> LevelManager:
	for node in get_tree().get_nodes_in_group("level_manager"):
		if node is LevelManager and node.is_inside_tree():
			return node
	return null


# Completing a level loads the next one; wait for that so tests stay isolated.
func _complete(manager: LevelManager) -> void:
	manager._complete_level()
	await SceneChanger.scene_loaded
	await physics_frames(10)


func _make_run(count: int, level_time: float) -> GhostRun:
	var run := GhostRun.new()
	for i in count:
		var t := float(i) / 30.0
		run.add_sample(t, Vector2(i * 3.5, -i * 0.25), "run" if i % 2 == 0 else "jump", i % 3 == 0, i % 5 != 0)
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
	metric("ghost_bytes_per_minute", _make_run(1800, 60.0).to_bytes().size())


func test_invalid_files_are_rejected() -> void:
	var bytes := _make_run(50, 2.0).to_bytes()
	check(GhostRun.from_bytes(PackedByteArray()) == null, "empty accepted")
	check(GhostRun.from_bytes(bytes.slice(0, 10)) == null, "tiny header accepted")
	check(GhostRun.from_bytes(bytes.slice(0, bytes.size() - 5)) == null, "truncated accepted")
	var wrong_version := bytes.duplicate()
	wrong_version.encode_u16(4, 99)
	check(GhostRun.from_bytes(wrong_version) == null, "wrong version accepted")
	var wrong_magic := bytes.duplicate()
	wrong_magic[0] = 0
	check(GhostRun.from_bytes(wrong_magic) == null, "wrong magic accepted")
	check(GhostRun.load_from("user://ghosts/does_not_exist.ghost") == null, "missing file gave a run")


func test_recording_matches_player_path() -> void:
	_reset_state()
	var level := await load_level(LEVEL)
	var recorder := _manager().get_ghost_recorder()
	if not check(recorder != null, "level has no ghost recorder"):
		return
	var before := recorder.run.sample_count()
	var t_before := GameManager.get_level_time()
	press(&"move_right")
	await physics_frames(120) # 2 s
	release_inputs()
	var run := recorder.run
	var count := run.sample_count()
	# Level time can run slower than wall time (the level clock ticks once per
	# frame at most), so the rate is checked against level time, not frames.
	var elapsed := GameManager.get_level_time() - t_before
	var expected := elapsed * GhostRecorder.SAMPLE_RATE
	check(elapsed > 0.5 and absf((count - before) - expected) <= 3.0, "expected ~%.1f samples in %.2f s of level time, got %d" % [expected, elapsed, count - before])
	for i in range(1, count):
		if run.times[i] <= run.times[i - 1]:
			check(false, "times not increasing at %d" % i)
			break
	# The last sample must be where the player really is.
	var last := run.positions[count - 1]
	check(last.distance_to(player().global_position) < 25.0, "last sample %s far from player %s" % [last, player().global_position])
	check(run.positions[count - 1].distance_to(run.positions[before]) > 20.0, "path did not move")
	_reset_state()


func test_best_only_saving() -> void:
	_reset_state()
	var level := await load_level(LEVEL)
	var manager := _manager()
	var path := GhostRun.path_for_level(LEVEL)

	# A skipped level saves nothing.
	LeaderboardManager.set_skip_detection(true)
	await _complete(manager)
	LeaderboardManager.clear_skip_detection()
	check(not FileAccess.file_exists(path), "skipped level saved a ghost")

	# A first completion is a new best and is saved.
	level = await load_level(LEVEL)
	manager = _manager()
	await physics_frames(30)
	await _complete(manager)
	check(FileAccess.file_exists(path), "new best did not save a ghost")
	var first := GhostRun.load_from(path)
	if not check(first != null, "saved ghost does not load"):
		return

	# A slower run (best time is unbeatable) must not overwrite it.
	GameManager._config.set_value("level_times", LEVEL, 0.001)
	GameManager.save_times()
	level = await load_level(LEVEL)
	manager = _manager()
	await physics_frames(60)
	await _complete(manager)
	var after_slow := GhostRun.load_from(path)
	check(after_slow != null and is_equal_approx(after_slow.level_time, first.level_time), "slower run overwrote the ghost")

	# A faster run (best time is huge) replaces it.
	GameManager._config.set_value("level_times", LEVEL, 100000.0)
	GameManager.save_times()
	level = await load_level(LEVEL)
	manager = _manager()
	await physics_frames(90)
	await _complete(manager)
	var after_fast := GhostRun.load_from(path)
	check(after_fast != null and not is_equal_approx(after_fast.level_time, first.level_time), "faster run did not replace the ghost")
	_reset_state()


func test_playback_survives_death_and_respects_setting() -> void:
	_reset_state()
	var run := _make_run(300, 10.0)
	run.save_to(GhostRun.path_for_level(LEVEL))
	var level := await load_level(LEVEL)
	var manager := _manager()
	var playback := manager.get_ghost_playback()
	if not check(playback != null, "no ghost playback although a ghost file exists"):
		return
	var sprite: Node = playback.get_node("BestRunGhost")
	check(not sprite.is_in_group("Player") and not playback.is_in_group("Player"), "ghost is in the Player group")
	check(not sprite.is_in_group("storable") and not playback.is_in_group("storable"), "ghost is in the storable group")
	check(sprite.modulate.a < 0.5, "ghost is not translucent")
	check(sprite.z_index <= player().get_node("AnimatedSprite2D").z_index, "ghost is not drawn behind the player")

	playback.set_manual_time(2.0)
	playback.apply_time(2.0)
	for t in [0.5, 2.0, 5.0, 8.0]:
		playback.apply_time(t)
		var i := int(round(t * 30.0))
		check(playback.global_position.distance_to(run.positions[i]) < 1.0,
			"ghost position at %.1f s is %s, expected near %s" % [t, playback.global_position, run.positions[i]])

	# Death and respawn must not remove the ghost.
	player().player_death.emit()
	await physics_frames(120)
	check(is_instance_valid(playback) and playback.is_inside_tree(), "ghost lost after death/respawn")
	check(manager.get_ghost_playback() == playback, "ghost replaced after death")

	# Past the end of the recording it hides.
	playback.apply_time(11.0)
	check(not playback.visible, "ghost still visible after the recording ended")

	# Setting off: no ghost node at all.
	GameOptions.set_ghost_enabled(false)
	level = await load_level(LEVEL)
	manager = _manager()
	check(manager.get_ghost_playback() == null, "ghost created although the setting is off")
	_reset_state()
