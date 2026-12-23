class_name PartRecorder
extends RefCounted

var part: RecordingPart

var _player: Player
var _things: Array[TrackRecorder] = []
var _hook: GrapplingHook
var _hook_track: RecordedHook
var _floors: FloorRecorder


func _init(player: Player, level: Node = null) -> void:
	_player = player
	_hook = player.get_node("GrapplingHook") as GrapplingHook
	if level != null:
		_floors = FloorRecorder.new(player, _collect(level))


func begin(start: float, interval: float) -> void:
	part = RecordingPart.new()
	part.start = start
	part.interval = interval
	_hook_track = null
	if _floors != null:
		_floors.begin_part()
	for thing in _things:
		thing.begin_part(part.names)


func sample() -> void:
	for thing in _things:
		thing.sample(part, _player.global_position)
	_sample_hook()
	if _floors != null:
		_floors.sample(part)
	part.player.add(_player, part.names)
	part.samples += 1


func _sample_hook() -> void:
	if _hook_track == null:
		if _hook.get_anchor() == null:
			return
		_hook_track = RecordedHook.new()
		_hook_track.first = part.samples
		part.tracks.append(_hook_track)
	_hook_track.add(_hook)


func take() -> RecordingPart:
	if _floors != null and part != null:
		_floors.end_part(part)
	var full := part
	part = null
	return full


func _collect(level: Node) -> Array[ReplayTrack]:
	var tracks: Array[ReplayTrack] = []
	for track: ReplayTrack in level.get_tree().get_nodes_in_group(ReplayTrack.GROUP):
		# nodes made in play have no lasting name to find them by
		if level.is_ancestor_of(track) and not String(level.get_path_to(track.target())).contains("@") and not track.is_rooted():
			tracks.append(track)
	tracks.sort_custom(func(a: ReplayTrack, b: ReplayTrack) -> bool: return b.is_greater_than(a))
	var names := NameTable.new()
	for track in tracks:
		_things.append(TrackRecorder.new(level, track, names))
	return tracks
