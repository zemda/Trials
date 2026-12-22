class_name PartRecorder
extends RefCounted

var part: RecordingPart

var _player: Player
var _things: Array[TrackRecorder] = []


func _init(player: Player, level: Node = null) -> void:
	_player = player
	if level != null:
		_collect(level)


func begin(start: float, interval: float) -> void:
	part = RecordingPart.new()
	part.start = start
	part.interval = interval
	for thing in _things:
		thing.begin_part(part.names)


func sample() -> void:
	for thing in _things:
		thing.sample(part, _player.global_position)
	part.player.add(_player, part.names)
	part.samples += 1


func take() -> RecordingPart:
	var full := part
	part = null
	return full


func _collect(level: Node) -> void:
	var tracks: Array[ReplayTrack] = []
	for track: ReplayTrack in level.get_tree().get_nodes_in_group(ReplayTrack.GROUP):
		# nodes made in play have no lasting name to find them by
		if level.is_ancestor_of(track) and not String(level.get_path_to(track.target())).contains("@") and not track.is_rooted():
			tracks.append(track)
	tracks.sort_custom(func(a: ReplayTrack, b: ReplayTrack) -> bool: return b.is_greater_than(a))
	var names := NameTable.new()
	for track in tracks:
		_things.append(TrackRecorder.new(level, track, names))
