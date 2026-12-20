extends TrialsTest
## rigged and procedural enemies are replayed as translucent copies that follow the recording

const RAM_LEVEL := "res://levels/level07/Level07.tscn"
const SPIDER_LEVEL := "res://levels/level05/Level05.tscn"
const FOLLOW := 2.0
const BUDGET_US := 200.0


func _span(track: WorldTrack.Track) -> float:
	var best := 0.0
	for i in range(1, track.positions.size()):
		best = maxf(best, track.pos_at(0).distance_to(track.positions[i]))
	return best


func _busiest_leg(guide: Guide, fragment: String) -> Array:
	var best_span := 0.0
	var best: Array = []
	for leg in guide.legs:
		var world := leg.world_track()
		for track in world.tracks:
			if track.path.contains(fragment) and world.find_pose(track.path) != null and _span(track) > best_span:
				best_span = _span(track)
				best = [leg, track]
	return best


func _follows(level_path: String, fragment: String) -> void:
	var level: LevelManager = await load_level(level_path)
	var found := _busiest_leg(Guide.load_for(level_path), fragment)
	if not check(not found.is_empty(), "%s guide records a moving %s with a pose" % [level_path, fragment]):
		return
	var leg: GuideLeg = found[0]
	var track: WorldTrack.Track = found[1]
	var playback := GuidePlayback.new()
	level.add_child(playback)
	playback.play(leg, player(), level)
	var world_playback := playback.figure().get_world_playback()
	var copy := world_playback.copy_for(track.path)
	if not check(copy != null, "%s has a copy in the guide" % track.path):
		playback.free()
		return
	var run := leg.run()
	var worst := 0.0
	var seen := 0
	for i in range(0, run.sample_count(), 3):
		if not track.visible_at(i):
			continue
		playback.figure().set_manual_time(run.times[i])
		worst = maxf(worst, copy.global_position.distance_to(track.pos_at(i)))
		seen += int(copy.visible)
	check(seen > 10 and worst <= FOLLOW, "%s copy follows the recording within %.0f px (seen %d, worst %.2f)" % [track.path, FOLLOW, seen, worst])
	check(copy.modulate == GhostPlayback.TINT, "%s copy is tinted like the ghost player" % track.path)
	var start := Time.get_ticks_usec()
	for i in 60:
		playback.figure().set_manual_time(run.times[i % run.sample_count()])
	var play_us := float(Time.get_ticks_usec() - start) / 60.0
	metric("pose_play_us_per_tick_" + fragment.to_lower(), play_us)
	check(play_us < BUDGET_US, "%s playback costs %.0f us per tick" % [fragment, play_us])
	playback.free()
	var recorder := WorldTrackRecorder.new()
	recorder.setup(level)
	recorder.sample()
	start = Time.get_ticks_usec()
	for i in 60:
		recorder.sample()
	var record_us := float(Time.get_ticks_usec() - start) / 60.0
	metric("pose_record_us_per_tick_" + fragment.to_lower(), record_us)
	check(record_us < BUDGET_US, "%s recording costs %.0f us per tick" % [fragment, record_us])


func test_guide_copy_of_the_ram_follows_the_recording() -> void:
	await _follows(RAM_LEVEL, "Ram")


func test_guide_copy_of_the_spider_follows_the_recording() -> void:
	await _follows(SPIDER_LEVEL, "Spider")


func test_pose_tracks_round_trip_and_old_files_stay_readable() -> void:
	var world := WorldTrack.new()
	world.sample_count = 3
	var track := WorldTrack.Track.new()
	track.path = "Enemies/Ram"
	track.positions = PackedVector2Array([Vector2(8, 8)])
	track.rotations = PackedFloat32Array([0.0])
	track.flags = PackedByteArray([WorldTrack.FLAG_VISIBLE])
	world.tracks.append(track)
	var pose := PoseTrack.new()
	pose.path = track.path
	pose.stride = 3
	pose.values = PackedInt32Array([1, -5, 7, 1, -4, 7, 2, -4, -2147483648])
	world.poses.append(pose)
	world.textures.id_of(load("res://assets/sprites/enemy/ram/ram_head.svg"))
	var bytes := world.to_bytes()
	var back := WorldTrack.from_bytes(bytes)
	if check(back != null and back.find_pose(track.path) != null, "a world with poses reads back"):
		check(back.find_pose(track.path).values == pose.values, "pose values survive the round trip")
		check(back.textures.paths == world.textures.paths, "the texture table survives the round trip")
	var old := WorldTrack.new()
	old.sample_count = 3
	old.tracks.append(track)
	var old_bytes := old.to_bytes().slice(0, -4)
	old_bytes.encode_u16(4, 1)
	var old_world := WorldTrack.from_bytes(old_bytes)
	check(old_world != null and old_world.tracks.size() == 1 and old_world.poses.is_empty(), "version 1 worlds still read")
