class_name TrackRecorder
extends RefCounted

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
var _since := -1
var _track: RecordedTrack
var _missed := 0
var _due := 0
var _sources: Dictionary[Node, ReplayTrack]


# sources is shared by the recorders and emptied after each sample
func _init(level: Node, path: String, source: ReplayTrack, pose: ReplayPose, at_rest: PackedInt32Array,
		changed: bool, sources: Dictionary[Node, ReplayTrack]) -> void:
	_level = level
	_path = path
	_source = source
	_pose = pose
	_at_rest = at_rest
	_row = at_rest.duplicate()
	_changed = changed
	_sources = sources


static func width(pose: ReplayPose) -> int:
	return RecordedTrack.POSE + (pose.stride() if pose != null else 0)


static func read(source: ReplayTrack, pose: ReplayPose, row: PackedInt32Array, names: NameTable) -> void:
	var place := source.read_pos()
	row[RecordedTrack.X] = roundi(place.x * RecordedTrack.GRAIN)
	row[RecordedTrack.Y] = roundi(place.y * RecordedTrack.GRAIN)
	row[RecordedTrack.TURN] = roundi(source.read_rot() * RecordedTrack.TURN_GRAIN)
	row[RecordedTrack.LOOK] = (RecordedTrack.SHOWN if source.read_visible() else 0) \
			| (RecordedTrack.FLIPPED if source.read_flip() else 0)
	if pose != null:
		pose.write(row, RecordedTrack.POSE, names)


func begin_part(names: NameTable) -> void:
	_names = names
	_track = null
	_since = -1
	_missed = 0
	_due = 0


# gives back the source of a far thing
func sample(part: RecordingPart, around: Vector2) -> ReplayTrack:
	# samples left out while it was far
	_missed += part.samples - _due
	_due = part.samples + 1
	var is_there := _find_source()
	if is_there:
		_near = _source.is_near(around, SLACK if _near else 0.0)
	if not _near:
		_since = -1
		_missed += 1
		return _source if is_there and _source.is_near_parent() else null
	if _since < 0:
		_since = part.samples
	if is_there:
		read(_source, _pose, _row, _names)
	else:
		_row[RecordedTrack.LOOK] = 0
	if _track == null and not _begins(part):
		return null
	if _missed > 0:
		_repeat(_hidden(), _missed)
		_missed = 0
	_track.rows.append_array(_row)
	return null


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


func _find_source() -> bool:
	if is_instance_valid(_source) and _source.is_inside_tree() and not _source.is_queued_for_deletion():
		return true
	var node := _level.get_node_or_null(_path)
	if node == null or node.is_queued_for_deletion():
		return false
	if _sources.is_empty():
		_sources.assign(ReplayTrack.by_target(node.get_tree()))
	var source: ReplayTrack = _sources.get(node)
	if source != null:
		_bind(source)
	return source != null


func _bind(source: ReplayTrack) -> void:
	_source = source
	_pose = source.make_pose()
	_row.resize(width(_pose))
