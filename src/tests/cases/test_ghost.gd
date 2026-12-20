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


func _complete(manager: LevelManager) -> void:
	manager.complete()
	await SceneChanger.scene_loaded
	await physics_frames(10)


func _effective_z(node: CanvasItem) -> int:
	var z := 0
	var n: Node = node
	while n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z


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


func test_only_the_fastest_recorded_run_is_kept() -> void:
	_reset_state()
	await load_level(LEVEL)
	var manager := _manager()
	var path := GhostRun.path_for_level(LEVEL)

	GameManager.session.mark_unranked(DebugTools.LEVEL_SKIP)
	await _complete(manager)
	check(not FileAccess.file_exists(path), "skipped level saved a ghost")

	BestTimes.new().offer_level(LEVEL, 0.001)
	GameManager.load_times()
	await load_level(LEVEL)
	manager = _manager()
	await physics_frames(60)
	await _complete(manager)
	check(FileAccess.file_exists(path), "first completed run did not save a ghost")
	var first := GhostRun.load_from(path)
	if not check(first != null, "saved ghost does not load"):
		return

	# A slower run must not overwrite it.
	await load_level(LEVEL)
	manager = _manager()
	await physics_frames(120)
	await _complete(manager)
	var after_slow := GhostRun.load_from(path)
	check(after_slow != null and is_equal_approx(after_slow.level_time, first.level_time), "slower run overwrote the ghost")

	await load_level(LEVEL)
	manager = _manager()
	await physics_frames(20)
	await _complete(manager)
	var after_fast := GhostRun.load_from(path)
	check(after_fast != null and after_fast.level_time < first.level_time - 0.1, "faster run did not replace the ghost")
	_reset_state()


func test_playback_survives_death_and_respects_setting() -> void:
	_reset_state()
	var run := _make_run(300, 10.0)
	run.save_to(GhostRun.path_for_level(LEVEL))
	await load_level(LEVEL)
	var manager := _manager()
	var playback := manager.get_ghost_playback()
	if not check(playback != null, "no ghost playback although a ghost file exists"):
		return
	var sprite: Node = playback.get_node("BestRunGhost")
	check(not sprite.is_in_group("Player") and not playback.is_in_group("Player"), "ghost is in the Player group")
	check(not sprite.is_in_group("storable") and not playback.is_in_group("storable"), "ghost is in the storable group")
	check(sprite.modulate.a < 0.5, "ghost is not translucent")
	check(_effective_z(sprite) < _effective_z(player().get_node("AnimatedSprite2D")), "ghost is not drawn behind the player")

	playback.set_manual_time(2.0)
	playback.apply_time(2.0)
	for t in [0.5, 2.0, 5.0, 8.0]:
		playback.apply_time(t)
		var i := int(round(t * 30.0))
		check(playback.global_position.distance_to(run.positions[i]) < 1.0,
			"ghost position at %.1f s is %s, expected near %s" % [t, playback.global_position, run.positions[i]])

	player().player_death.emit()
	await physics_frames(120)
	check(is_instance_valid(playback) and playback.is_inside_tree(), "ghost lost after death/respawn")
	check(manager.get_ghost_playback() == playback, "ghost replaced after death")

	playback.apply_time(11.0)
	check(not playback.visible, "ghost still visible after the recording ended")

	GameOptions.set_ghost_enabled(false)
	await load_level(LEVEL)
	manager = _manager()
	check(manager.get_ghost_playback() == null, "ghost created although the setting is off")
	check(not manager.get_ghost_recorder().has_world_recorder(), "world recorder active although the setting is off")
	_reset_state()


func _make_v1_bytes(run: GhostRun) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = false
	buf.put_u32(GhostRun.MAGIC)
	buf.put_u16(GhostRun.VERSION_V1)
	buf.put_float(run.level_time)
	buf.put_u32(run.times.size())
	buf.put_u8(run.anim_names.size())
	for anim_name in run.anim_names:
		var utf8 := anim_name.to_utf8_buffer()
		buf.put_u8(mini(utf8.size(), 255))
		buf.put_data(utf8.slice(0, 255))
	for i in run.times.size():
		buf.put_float(run.times[i])
		buf.put_float(run.positions[i].x)
		buf.put_float(run.positions[i].y)
		buf.put_u8(run.anim_ids[i])
		buf.put_u8(run.flags[i])
	return buf.data_array


func _check_visual_only(node: Node, label: String) -> bool:
	if node.get_script() != null:
		return check(false, "%s has a script attached (%s)" % [label, node.name])
	if not node.get_groups().is_empty():
		return check(false, "%s has groups %s" % [label, node.get_groups()])
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return check(false, "%s contains physics node %s" % [label, node.get_class()])
	if node.is_processing() or node.is_physics_processing():
		return check(false, "%s has processing enabled on %s" % [label, node.name])
	for child in node.get_children():
		if not _check_visual_only(child, label):
			return false
	return true


func test_old_v1_ghost_without_world_track_still_plays() -> void:
	_reset_state()
	var run := _make_run(60, 2.0)
	var v1_bytes := _make_v1_bytes(run)
	var loaded := GhostRun.from_bytes(v1_bytes)
	if not check(loaded != null and loaded.world == null, "v1 ghost did not load without a world track"):
		return
	check(loaded.sample_count() == 60, "v1 sample count mismatch")
	var path := GhostRun.path_for_level(LEVEL)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(v1_bytes)
	file.close()
	await load_level(LEVEL)
	var playback := _manager().get_ghost_playback()
	if not check(playback != null, "v1 ghost did not start playback"):
		_reset_state()
		return
	check(playback.get_world_playback() == null, "v1 ghost unexpectedly created world playback")
	playback.set_manual_time(1.0)
	check(playback.global_position.distance_to(run.positions[30]) < 1.0, "v1 ghost did not play player path")
	var with_world := _make_run(10, 0.3)
	var wt := WorldTrack.new()
	wt.sample_count = 10
	var tr := WorldTrack.Track.new()
	tr.path = "Crates/HookCrate"
	tr.channels = WorldTrack.CH_POS
	for i in 10:
		tr.positions.append(Vector2(float(i) * 8.0, 0.0))
	tr.rotations = PackedFloat32Array([0.0])
	tr.flags = PackedByteArray([WorldTrack.FLAG_VISIBLE])
	wt.tracks.append(tr)
	with_world.world = wt
	var v2_bytes := with_world.to_bytes()
	var rt := GhostRun.from_bytes(v2_bytes)
	check(rt != null and rt.world != null and rt.world.tracks.size() == 1, "v2 ghost with world track did not round-trip")
	check(GhostRun.from_bytes(v2_bytes.slice(0, v2_bytes.size() - 3)) == null, "truncated world track accepted")
	_reset_state()


func test_ghost_world_follows_pulled_crate_and_stays_fast() -> void:
	_reset_state()
	var route := LevelRoute.for_level(LEVEL8)
	if not check(route != null, "level 8 route missing"):
		return
	add_child(route)
	await route.begin()
	await route.respawn_at(2)
	var pulled: bool = await route.call("play_crane_step")
	if not check(pulled, "level 8 crane step did not pull the crate"):
		route.queue_free()
		_reset_state()
		return
	var recorder := _manager().get_ghost_recorder()
	var best := recorder.finish(GameManager.get_level_time())
	route.queue_free()
	await get_tree().process_frame
	if not check(best.world != null and not best.world.tracks.is_empty(), "best run recorded no world tracks"):
		_reset_state()
		return
	var crate_track: WorldTrack.Track = null
	var max_span := 0.0
	for track in best.world.tracks:
		if track.path.contains("HookCrate"):
			var p0 := track.pos_at(0)
			for i in range(1, best.world.sample_count):
				var d := p0.distance_to(track.pos_at(i))
				if d > max_span:
					max_span = d
					crate_track = track
	if not check(crate_track != null and max_span > 32.0, "no moving HookCrate track recorded (max span %.1f)" % max_span):
		_reset_state()
		return
	best.save_to(GhostRun.path_for_level(LEVEL8))

	await load_level(LEVEL8)
	var manager := _manager()
	var playback := manager.get_ghost_playback()
	var world_pb := playback.get_world_playback() if playback != null else null
	if not check(world_pb != null and world_pb.copy_count() > 0, "ghost playback built no world copies"):
		_reset_state()
		return
	var real_crate := manager.get_node_or_null(crate_track.path) as Node2D
	var crate_copy := world_pb.copy_for(crate_track.path)
	if not check(real_crate != null and crate_copy != null, "crate copy missing for %s" % crate_track.path):
		_reset_state()
		return
	_check_visual_only(crate_copy, "crate copy")
	check(crate_copy.modulate.a < 0.5, "crate copy is not translucent")
	check(_effective_z(crate_copy) < _effective_z(real_crate), "crate copy is not drawn behind real crate")

	var home := real_crate.global_position
	var i_same := -1
	var i_moved := -1
	for i in best.sample_count():
		var dist := crate_track.pos_at(i).distance_to(home)
		if i_same == -1 and dist < 1.0:
			i_same = i
		if dist > 32.0:
			i_moved = i
	check(i_same >= 0 and i_moved >= 0, "crate track missing stationary or moved samples")
	if i_same >= 0:
		playback.set_manual_time(best.times[i_same])
		check(not crate_copy.visible, "crate copy visible while matching real crate within 2 px")
	if i_moved >= 0:
		playback.set_manual_time(best.times[i_moved])
		check(crate_copy.visible, "crate copy hidden while away from real crate")
		check(crate_copy.global_position.distance_to(crate_track.pos_at(i_moved)) < 1.0,
				"crate copy at %s, expected %s" % [crate_copy.global_position, crate_track.pos_at(i_moved)])
		check(real_crate.global_position.distance_to(home) < 1.0, "real crate moved during ghost playback")

	var bench_rec := WorldTrackRecorder.new()
	bench_rec.setup(manager)
	for _w in 4:
		bench_rec.sample()
	var t0 := Time.get_ticks_usec()
	for _s in 60:
		bench_rec.sample()
	var rec_us_per_tick := float(Time.get_ticks_usec() - t0) / 240.0
	metric("ghost_world_record_us_per_tick", rec_us_per_tick)
	check(rec_us_per_tick < 200.0, "world recording cost %.1f us/tick exceeds 200 us" % rec_us_per_tick)

	var duration := best.times[best.sample_count() - 1]
	for _w in 4:
		playback.apply_time(duration * 0.5)
	var t1 := Time.get_ticks_usec()
	for k in 240:
		playback.apply_time(duration * float(k) / 240.0)
	var play_us_per_tick := float(Time.get_ticks_usec() - t1) / 240.0
	metric("ghost_world_play_us_per_tick", play_us_per_tick)
	check(play_us_per_tick < 200.0, "world playback cost %.1f us/tick exceeds 200 us" % play_us_per_tick)

	playback.set_manual_time(duration + 1.0)
	check(not playback.visible, "ghost still visible after ending")
	check(world_pb.copy_count() == 0 and world_pb.container() == null, "world copies not freed after ghost ended")
	check(playback.get_node_or_null("GhostWorld") == null, "GhostWorld container still attached after ghost ended")
	_reset_state()


func test_v3_rig_ghost_round_trip_and_fallbacks() -> void:
	_reset_state()
	GameOptions.set_rig_enabled(true)
	await load_level(LEVEL)
	var origin := player().global_position
	var run := GhostRun.new()
	var dash_bits := 1 << RigStateCodec.SHIFT_ABILITY
	for i in 60:
		var bits := dash_bits if i >= 20 and i < 35 else RigStateCodec.BIT_FLOOR
		run.add_sample(float(i) / 30.0, origin + Vector2(float(i) * 4.0, 0.0), "run", false, true, bits)
	run.level_time = 2.0
	var v3_bytes := run.to_bytes()
	var loaded := GhostRun.from_bytes(v3_bytes)
	if not check(loaded != null and loaded.has_rig_data(), "v3 ghost lost rig data on round trip"):
		return
	check(loaded.rig_state_at(25) == dash_bits, "v3 rig state mismatch")
	check(GhostRun.from_bytes(v3_bytes.slice(0, v3_bytes.size() - 3)) == null, "truncated v3 ghost accepted")

	var playback := GhostPlayback.new()
	_manager().add_child(playback)
	playback.setup(loaded, player())
	check(playback.uses_rig(), "v3 ghost should drive a rig when rig_enabled is on")
	check(not playback.get_node("BestRunGhost").visible, "canned ghost sprite should hide when rig is on")
	playback.set_manual_time(0.9)
	check(playback.rig().get_node("Modes").current_state.state_name == &"DASH", "ghost rig follows recorded ability")
	playback.queue_free()

	var leg := GuideLeg.new()
	leg.ghost = v3_bytes
	for i in loaded.sample_count():
		leg.lines.append(PackedVector2Array())
	var guide_pb := GuidePlayback.new()
	_manager().add_child(guide_pb)
	guide_pb.play(leg, player())
	check((guide_pb.figure() as GhostPlayback).uses_rig(), "v3 guide playback uses the rig")
	guide_pb.queue_free()

	var v2_run := _make_run(30, 1.0)
	var v2_loaded := GhostRun.from_bytes(v2_run.to_bytes())
	check(v2_loaded != null and not v2_loaded.has_rig_data(), "v2 ghost unexpectedly has rig data")
	var v2_pb := GhostPlayback.new()
	_manager().add_child(v2_pb)
	v2_pb.setup(v2_loaded, player())
	check(not v2_pb.uses_rig() and v2_pb.get_node("BestRunGhost").visible, "v2 ghost did not fall back to canned frames")
	v2_pb.queue_free()

	GameOptions.set_rig_enabled(false)
	var off_pb := GhostPlayback.new()
	_manager().add_child(off_pb)
	off_pb.setup(loaded, player())
	check(not off_pb.uses_rig() and off_pb.get_node("BestRunGhost").visible, "v3 ghost used rig while rig_enabled is off")
	off_pb.queue_free()
	GameOptions.set_rig_enabled(true)
	_reset_state()


func test_a_recall_is_recorded_as_a_jump() -> void:
	_reset_state()
	await load_level(LEVEL)
	var recorder := _manager().get_ghost_recorder()
	if not check(recorder != null, "level has no ghost recorder"):
		return
	player().abilities.set_all(AbilityCatalog.flag(PlayerAbilities.RECALL))
	var before := recorder.run.sample_count()
	press(&"move_right")
	await physics_frames(66)
	release_inputs()
	var at := player().global_position
	press(AbilityInputs.RECALL)
	await physics_frames(2)
	release(AbilityInputs.RECALL)
	await physics_frames(20)
	var run := recorder.run
	var widest := 0.0
	for i in range(maxi(before, 1), run.sample_count()):
		widest = maxf(widest, run.positions[i].distance_to(run.positions[i - 1]))
	check(player().global_position.distance_to(at) > 60.0, "recall moved the player from %s to %s in %s" % [at, player().global_position, player().fsm.current_state.state_name])
	check(widest > 60.0, "the blink shows as one jump between samples, widest step %.1f" % widest)
	_reset_state()
