extends TrialsTest
## every recorded enemy and hazard comes back as a copy that moves like the live one

const MOTH_LEVEL := "res://levels/level14/Level14.tscn"
const SWEEP_LEVELS := [
	"res://levels/level05/Level05.tscn",
	"res://levels/level07/Level07.tscn",
	"res://levels/level14/Level14.tscn",
	"res://levels/level16/Level16.tscn",
	"res://levels/level20/Level20.tscn",
]
const TICKS := 150
const PROBES := [30, 80, 140]


func _record(level: Node, probe: Callable) -> WorldTrack:
	var recorder := WorldTrackRecorder.new()
	recorder.setup(level)
	for tick in TICKS:
		await physics_frames(1)
		recorder.sample()
		if PROBES.has(tick):
			probe.call(tick)
	return recorder.finish()


func _playback(world: WorldTrack, level: Node) -> GhostWorldPlayback:
	var playback := GhostWorldPlayback.new()
	playback.setup(world, level, player())
	return playback


func test_moth_swarms_fly_in_the_replay() -> void:
	var level := await load_level(MOTH_LEVEL)
	var swarms := level.find_children("*", "MothSwarm", true, false)
	if not check(not swarms.is_empty(), "level 14 has moth swarms"):
		return
	var live := {}
	var world := await _record(level, func(tick: int) -> void:
		for swarm: MothSwarm in swarms:
			live[[swarm.get_path(), tick]] = swarm.cloud.clock())
	var playback := _playback(world, level)
	var moved := 0
	for swarm: MothSwarm in swarms:
		var path := str(level.get_path_to(swarm))
		var copy := playback.copy_for(path)
		if not check(copy != null, "%s has a replay copy" % path):
			continue
		var cloud := copy.get_child(0) as MothCloud
		if not check(cloud != null and cloud.driven, "%s copy is a driven moth cloud" % path):
			continue
		var previous := -1.0
		for tick in PROBES:
			playback.apply(tick, tick, 0.0)
			var clock := cloud.clock()
			check_near(clock, live[[swarm.get_path(), tick]], 0.002, "%s clock at tick %d" % [path, tick])
			if previous >= 0.0 and clock > previous:
				moved += 1
			previous = clock
	check(moved > 0, "the replayed moths move between ticks")
	playback.clear()


func test_replay_copies_follow_the_live_nodes() -> void:
	for path in SWEEP_LEVELS:
		var level := await load_level(path)
		var live := {}
		var world := await _record(level, func(tick: int) -> void:
			for track in level.get_tree().get_nodes_in_group(ReplayTrack.GROUP):
				var node := (track as ReplayTrack).target()
				if node != null and level.is_ancestor_of(node) and (track as ReplayTrack).read_visible():
					live[[str(level.get_path_to(node)), tick]] = node.global_position)
		var playback := _playback(world, level)
		var compared := 0
		var off := PackedStringArray()
		for tick in PROBES:
			playback.apply(tick, tick, 0.0)
			for track in world.tracks:
				var key := [track.path, tick]
				var copy := playback.copy_for(track.path)
				if copy == null or not live.has(key) or not copy.visible:
					continue
				compared += 1
				if copy.global_position.distance_to(live[key]) > 2.0:
					off.append("%s@%d" % [track.path, tick])
		check(compared > 0, "%s: copies were compared with live nodes" % path)
		check(off.is_empty(), "%s: copies away from the live node: %s" % [path, ", ".join(off)])
		playback.clear()


func test_every_enemy_and_hazard_is_recorded() -> void:
	for path in SWEEP_LEVELS:
		var level := await load_level(path)
		var untracked := PackedStringArray()
		var shades := 0
		var world := await _record(level, func(_tick: int) -> void: pass)
		for node in level.find_children("*", "Node2D", true, true):
			var scene := node.scene_file_path
			if scene.begins_with("res://nodes/enemy/") or scene.begins_with("res://nodes/hazard/"):
				if ReplayTrack.find(node) == null:
					untracked.append(str(level.get_path_to(node)))
		for track in world.tracks:
			if level.get_node_or_null(track.path) is Shade:
				shades += 1
		check(untracked.is_empty(), "%s: enemies or hazards without a ReplayTrack: %s" % [path, ", ".join(untracked)])
		metric("replay_shades_" + path.get_file().get_basename().to_lower(), shades)


func test_every_recorded_node_gets_a_replay_copy() -> void:
	for path in SWEEP_LEVELS:
		var level := await load_level(path)
		var world := await _record(level, func(_tick: int) -> void: pass)
		var playback := _playback(world, level)
		var missing := PackedStringArray()
		for track in world.tracks:
			if level.get_node_or_null(track.path) != null and playback.copy_for(track.path) == null:
				missing.append(track.path)
		check(missing.is_empty(), "%s: tracks without a replay copy: %s" % [path, ", ".join(missing)])
		metric("replay_copies_" + path.get_file().get_basename().to_lower(), playback.copy_count())
		playback.clear()
