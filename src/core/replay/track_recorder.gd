class_name TrackRecorder
extends RefCounted

## stays near this much longer (px)
const SLACK := 64.0

var _level: Node
var _path := ""
var _source: ReplayTrack
var _pose: ReplayPose
var _names: NameTable
var _row := PackedInt32Array()
var _at_rest := PackedInt32Array()
var _changed := false
var _near := false
## the sample it came near at, or -1
var _since := -1
var _track: RecordedTrack
var _missed := 0


func _init(level: Node, source: ReplayTrack, names: NameTable) -> void:
	_level = level
	_names = names
	_path = String(level.get_path_to(source.target()))
	_bind(source)
	_read()
	_at_rest = _row.duplicate()
	_changed = _pose != null or source.always


func begin_part(names: NameTable) -> void:
	_names = names
	_track = null
	_since = -1
	_missed = 0


func sample(part: RecordingPart, around: Vector2) -> void:
	var is_there := _find_source()
	if is_there:
		_near = _source.is_near(around, SLACK if _near else 0.0)
	if not _near:
		_since = -1
		_missed += 1
		return
	if _since < 0:
		_since = part.samples
	if is_there:
		_read()
	else:
		_row[RecordedTrack.LOOK] = 0
	if _track == null and not _begins(part):
		return
	if _missed > 0:
		_repeat(_hidden(), _missed)
		_missed = 0
	_track.rows.append_array(_row)


# from where it came near if this is its first change, so it does not appear out of nothing
func _begins(part: RecordingPart) -> bool:
	var first := part.samples
	if not _changed:
		if not _differs():
			return false
		_changed = true
		first = _since
	elif _row[RecordedTrack.LOOK] & RecordedTrack.SHOWN == 0:
		return false
	_track = RecordedTrack.new()
	_track.path = _path
	_track.columns = _row.size()
	_track.first = first
	part.tracks.append(_track)
	_missed = 0
	_repeat(_at_rest, part.samples - first)
	return true


func _read() -> void:
	var place := _source.read_pos()
	_row[RecordedTrack.X] = roundi(place.x * RecordedTrack.GRAIN)
	_row[RecordedTrack.Y] = roundi(place.y * RecordedTrack.GRAIN)
	_row[RecordedTrack.TURN] = roundi(_source.read_rot() * RecordedTrack.TURN_GRAIN)
	_row[RecordedTrack.LOOK] = (RecordedTrack.SHOWN if _source.read_visible() else 0) \
			| (RecordedTrack.FLIPPED if _source.read_flip() else 0)
	if _pose != null:
		_pose.write(_row, RecordedTrack.POSE, _names)


func _differs() -> bool:
	for i in RecordedTrack.POSE:
		if _row[i] != _at_rest[i]:
			return true
	return false


func _hidden() -> PackedInt32Array:
	var row := _track.rows.slice(-_track.columns)
	row[RecordedTrack.LOOK] = 0
	return row


func _repeat(row: PackedInt32Array, times: int) -> void:
	for i in times:
		_track.rows.append_array(row)


# a respawn builds many things anew
func _find_source() -> bool:
	if is_instance_valid(_source) and _source.is_inside_tree() and not _source.is_queued_for_deletion():
		return true
	var node := _level.get_node_or_null(_path)
	if node == null or node.is_queued_for_deletion():
		return false
	var source := ReplayTrack.find(node)
	if source != null:
		_bind(source)
	return source != null


func _bind(source: ReplayTrack) -> void:
	_source = source
	_pose = source.make_pose()
	_row.resize(RecordedTrack.POSE + (_pose.stride() if _pose != null else 0))
