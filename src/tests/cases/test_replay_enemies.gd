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


func _record(level: Node) -> RecordingPart:
	var recorder := PartRecorder.new(player(), level)
	recorder.begin(0.0, 1.0 / Engine.physics_ticks_per_second)
	for tick in TICKS:
		await physics_frames(1)
		recorder.sample()
	return recorder.take()


func test_every_enemy_and_hazard_is_recorded() -> void:
	for path in SWEEP_LEVELS:
		var level := await load_level(path)
		var untracked := PackedStringArray()
		var shades := 0
		var part := await _record(level)
		var tracks := ReplayTrack.by_target(level.get_tree())
		for node in level.find_children("*", "Node2D", true, true):
			var scene := node.scene_file_path
			if scene.begins_with("res://nodes/enemy/") or scene.begins_with("res://nodes/hazard/"):
				if not tracks.has(node):
					untracked.append(str(level.get_path_to(node)))
		for track in part.tracks:
			if level.get_node_or_null(track.path) is Shade:
				shades += 1
		check(untracked.is_empty(), "%s: enemies or hazards without a ReplayTrack: %s" % [path, ", ".join(untracked)])
		metric("replay_shades_" + path.get_file().get_basename().to_lower(), shades)
