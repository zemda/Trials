class_name PartRecorder
extends RefCounted

var part: RecordingPart

var _player: Player
var _level: Node
# as things were at the start, shared with the twin
var _paths := PackedStringArray()
var _starts: Array[ReplayTrack] = []
var _rows: Array[PackedInt32Array] = []
var _changed := PackedByteArray()
# made once the thing comes near
var _things: Array[TrackRecorder] = []
# the source of a far thing, of which only the parent is looked at
var _resting: Array[ReplayTrack] = []
var _hook: GrapplingHook
var _hook_track: RecordedHook
var _floors: FloorRecorder
var _sources: Dictionary[Node, ReplayTrack] = {}


func _init(player: Player, level: Node = null) -> void:
	_player = player
	_level = level
	_hook = player.get_node("GrapplingHook") as GrapplingHook
	if level != null:
		_floors = FloorRecorder.new(player, _collect(level))


func twin() -> PartRecorder:
	var other := PartRecorder.new(_player)
	other._level = _level
	other._paths = _paths
	other._starts = _starts
	other._rows = _rows
	other._changed = _changed
	other._things = _things.duplicate()
	other._resting = _resting.duplicate()
	for i in _things.size():
		if _things[i] != null:
			other._things[i] = other._recorder(i, _starts[i].make_pose())
	if _floors != null:
		other._floors = _floors.twin()
	return other


func begin(start: float, interval: float) -> void:
	part = RecordingPart.new()
	part.start = start
	part.interval = interval
	_hook_track = null
	if _floors != null:
		_floors.begin_part()
	for thing in _things:
		if thing != null:
			thing.begin_part(part.names)


func sample() -> void:
	var around := _player.global_position
	for i in _things.size():
		if is_instance_valid(_resting[i]):
			var source := _resting[i]
			if source.is_inside_tree() and not source.is_queued_for_deletion():
				var away := ((source.get_parent() as Node2D).global_position - around).abs()
				if away.x >= ReplayTrack.REACH.x or away.y >= ReplayTrack.REACH.y:
					continue
		if _things[i] == null:
			_things[i] = _recorder(i, null)
		_resting[i] = _things[i].sample(part, around)
	_sources.clear()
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
	var names := NameTable.new()
	# a group comes in tree order
	for track: ReplayTrack in level.get_tree().get_nodes_in_group(ReplayTrack.GROUP):
		if not level.is_ancestor_of(track):
			continue
		var path := String(level.get_path_to(track.target()))
		if path.contains("@") or track.is_rooted():
			continue
		var pose := track.make_pose()
		var row := PackedInt32Array()
		row.resize(TrackRecorder.width(pose))
		TrackRecorder.read(track, pose, row, names)
		_paths.append(path)
		_starts.append(track)
		_rows.append(row)
		_changed.append(int(pose != null or track.always))
		_things.append(null)
		_resting.append(null)
		var i := _things.size() - 1
		if pose != null:
			_things[i] = _recorder(i, pose)
		elif track.is_near_parent():
			_resting[i] = track
	return _starts


func _recorder(i: int, pose: ReplayPose) -> TrackRecorder:
	var source: ReplayTrack = _starts[i] if is_instance_valid(_starts[i]) else null
	var thing := TrackRecorder.new(_level, _paths[i], source, pose, _rows[i], _changed[i] != 0, _sources)
	if part != null:
		thing.begin_part(part.names)
	return thing
