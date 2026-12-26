class_name GhostWorldPlayback
extends RefCounted

const Z_INDEX: int = -1
const FADE_SPEED := 5.0


class Copy:
	extends RefCounted
	var path := ""
	var root: Node2D
	var source: ReplayTrack
	var pose: ReplayPose
	var look: GhostVisualCopy.Result
	var track: RecordedTrack
	var row := -1
	var strength := 0.0


var _level: Node
var _container := Node2D.new()
var _copies: Dictionary[String, Copy] = {}
var _active: Array[Copy] = []
var _part: RecordingPart
var _floors: GhostFloors
var _sources: Dictionary[Node, ReplayTrack] = {}


## built at once, a live one may be gone later
func _init(level: Node, owner: Node2D, player: Player, paths: PackedStringArray) -> void:
	_level = level
	_container.name = "GhostWorld"
	_container.top_level = true
	_container.z_index = Z_INDEX
	_container.z_as_relative = false
	_container.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	owner.add_child(_container)
	_floors = GhostFloors.new(player)
	_container.add_child(_floors)
	for path in paths:
		var source := _find_source(path)
		if source != null:
			_add_copy(path, source)
	_sources.clear()


func container() -> Node2D:
	return _container


func copy_for(path: String) -> Node2D:
	return _copies[path].root if _copies.has(path) else null


func show_at(part: RecordingPart, at: float, fade: float) -> void:
	if part != _part:
		_turn_to(part)
	_floors.show_at(part, at, fade)
	for copy in _active:
		var there := copy.track != null and _is_there(copy.track, int(at) - copy.track.first)
		if there and not _place(copy, at - copy.track.first):
			copy.strength = 0.0
		else:
			copy.strength = move_toward(copy.strength, 1.0 if there else 0.0, fade)
		copy.root.visible = copy.strength > 0.0
		copy.root.modulate.a = GhostPlayback.TINT.a * copy.strength
	_sources.clear()


func _turn_to(part: RecordingPart) -> void:
	_part = part
	for copy in _active:
		copy.track = null
	_active.assign(_active.filter(func(copy: Copy) -> bool: return copy.strength > 0.0))
	if part == null:
		return
	for track in part.tracks:
		var copy: Copy = _copies.get(track.path)
		if copy != null and track.columns == RecordedTrack.POSE + (copy.pose.stride() if copy.pose != null else 0):
			copy.track = track
			copy.row = -1
			if copy.strength == 0.0:
				_active.append(copy)


func _is_there(track: RecordedTrack, row: int) -> bool:
	return row >= 0 and row < track.size() and track.is_shown_at(row)


func _place(copy: Copy, at: float) -> bool:
	var track := copy.track
	var row := int(at)
	var place := track.place_between(at)
	if copy.pose != null:
		copy.root.global_position = place
		if not copy.pose.play(_part, track, at) and row != copy.row:
			copy.row = row
			copy.pose.apply(track.rows, row * track.columns + RecordedTrack.POSE, _part.names)
		return true
	if not is_instance_valid(copy.source) or not copy.source.is_inside_tree():
		copy.source = _find_source(copy.path)
	var turn := track.turn_between(at)
	if copy.source != null and copy.source.ghost_hidden(place, turn):
		return false
	copy.look.place(place, turn, track.is_flipped_at(row))
	return copy.root.visible


func _find_source(path: String) -> ReplayTrack:
	var node := _level.get_node_or_null(path)
	if node == null or node.is_queued_for_deletion():
		return null
	if _sources.is_empty():
		_sources = ReplayTrack.by_target(node.get_tree())
	return _sources.get(node)


func _add_copy(path: String, source: ReplayTrack) -> void:
	var copy := Copy.new()
	copy.path = path
	copy.source = source
	copy.pose = source.make_pose()
	var copy_name := path.replace("/", "_")
	if copy.pose != null:
		copy.root = GhostVisualCopy.new_root(copy_name)
		copy.pose.build_copy(copy.root)
	else:
		copy.look = source.build_copy(copy_name)
		if copy.look == null:
			push_error("replay: %s has nothing to copy, give it a pose" % path)
			return
		copy.root = copy.look.root
	_container.add_child(copy.root)
	_copies[path] = copy
