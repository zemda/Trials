extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"


func test_a_part_comes_back_as_it_was_packed() -> void:
	var part := RecordingPart.new()
	part.start = 12.5
	part.interval = 1.0 / 30.0
	part.samples = 200
	part.names.number_of("run")
	var track := RecordedTrack.new()
	track.path = "Traps/Saw"
	track.first = 40
	for i in 200:
		for column in part.player.columns:
			part.player.rows.append(roundi(sin(i * 0.1 * column) * 300.0) if column < 8 else -1)
		if i >= track.first:
			track.rows.append_array(PackedInt32Array([i * i, -2147483648 if i % 9 == 0 else 2147483647, 5, i % 2]))
	part.tracks.append(track)
	var back := RecordingPart.unpack(part.pack())
	check(back.start == 12.5 and back.samples == 200 and is_equal_approx(back.end(), part.end()), "the time changed")
	check(back.player.rows == part.player.rows, "the player changed")
	check(back.names.name_of(1) == "run", "the names changed")
	check(back.tracks.size() == 1 and back.tracks[0].path == track.path and back.tracks[0].first == 40, "the track changed")
	check(back.tracks[0].rows == track.rows, "the rows changed")


func test_a_recording_follows_the_player_without_a_gap() -> void:
	var level := await load_level(LEVEL)
	var parts: Array[RecordingPart] = []
	var recorder := GhostRecorder.new()
	recorder.setup(player(), level)
	recorder.part_closed.connect(parts.append)
	level.add_child(recorder)
	var seen := {}
	press(&"move_right")
	for tick in 1000:
		await physics_frames(1)
		seen[roundi(GameManager.get_level_time() * 60.0)] = player().global_position
	release_inputs()
	recorder.close_part()
	if not check(parts.size() == 2, "%d parts" % parts.size()):
		return
	check(is_equal_approx(parts[0].end(), parts[1].start + (GhostRecorder.OVERLAP - 1) * parts[1].interval), "the parts do not overlap")
	var worst := 0.0
	for part in parts:
		for i in part.samples:
			var at: Variant = seen.get(roundi((part.start + i * part.interval) * 60.0))
			if at != null:
				worst = maxf(worst, part.player.place_at(i).distance_to(at))
	check(worst < 0.05, "the recording is %.2f px off" % worst)
