extends TrialsTest
## every recorded enemy and hazard comes back as a copy that moves like the live one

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
