class_name WorldTrackRecorder
extends RefCounted


class Entry:
	extends RefCounted
	var path: String
	var source: ReplayTrack
	var always := false
	var pose: ReplayPose
	var pose_values: PackedInt32Array = PackedInt32Array()
	var positions: PackedVector2Array = PackedVector2Array()
	var rotations: PackedFloat32Array = PackedFloat32Array()
	var flags: PackedByteArray = PackedByteArray()
	var last_pos: Vector2
	var last_rot: float
	var last_flags: int


var _level: Node
var _entries: Array[Entry] = []
var _sample_count: int = 0
var _textures := TextureTable.new()


func setup(level: Node) -> void:
	_level = level
	_entries.clear()
	_sample_count = 0
	_textures = TextureTable.new()
	_collect(level)


func sample() -> void:
	for entry in _entries:
		var source := entry.source
		if not is_instance_valid(source) or source.is_queued_for_deletion() or not source.is_inside_tree():
			var rebound := _find_source(entry.path)
			if rebound != null:
				_bind_entry(entry, rebound)
				source = rebound
			else:
				entry.last_flags &= ~WorldTrack.FLAG_VISIBLE
				_hold(entry)
				continue
		var pos := source.read_pos()
		var rot := source.read_rot()
		var fl := (WorldTrack.FLAG_VISIBLE if source.read_visible() else 0) | (WorldTrack.FLAG_FLIP if source.read_flip() else 0)
		entry.last_pos = pos
		entry.last_rot = rot
		entry.last_flags = fl
		entry.positions.append(pos)
		entry.rotations.append(rot)
		entry.flags.append(fl)
		if entry.pose != null:
			entry.pose_values.append_array(entry.pose.read(_textures))
	_sample_count += 1


## one more sample in which nothing moves
func hold() -> void:
	for entry in _entries:
		_hold(entry)
	_sample_count += 1


## a channel that did not change is a single value
func samples_from(first: int) -> Dictionary:
	var tracks := {}
	for entry in _entries:
		var stride := entry.pose.stride() if entry.pose != null else 0
		tracks[entry.path] = [
			_folded(entry.positions.slice(first)),
			_folded(entry.rotations.slice(first)),
			_folded(entry.flags.slice(first)),
			entry.pose_values.slice(first * stride),
		]
	return {"count": _sample_count - first, "textures": _textures.paths, "tracks": tracks}


func add_samples(samples: Dictionary) -> void:
	var count: int = samples.count
	_textures.set_paths(samples.textures)
	for entry in _entries:
		if samples.tracks.has(entry.path):
			_unfold(entry, samples.tracks[entry.path], count)
		else:
			for i in count:
				_hold(entry)
	_sample_count += count


func finish() -> WorldTrack:
	var world := WorldTrack.new()
	world.sample_count = _sample_count
	world.textures = _textures
	if _sample_count == 0:
		return world
	for entry in _entries:
		var channels := _changed_channels(entry)
		if channels == 0 and entry.pose == null and not entry.always:
			continue
		var track := WorldTrack.Track.new()
		track.path = entry.path
		track.channels = channels
		if (channels & WorldTrack.CH_POS) != 0:
			track.positions = entry.positions
		else:
			track.positions = PackedVector2Array([entry.positions[0]])
		if (channels & WorldTrack.CH_ROT) != 0:
			track.rotations = entry.rotations
		else:
			track.rotations = PackedFloat32Array([entry.rotations[0]])
		if (channels & WorldTrack.CH_FLAGS) != 0:
			track.flags = entry.flags
		else:
			track.flags = PackedByteArray([entry.flags[0]])
		world.tracks.append(track)
		if entry.pose != null:
			var pose := PoseTrack.new()
			pose.path = entry.path
			pose.stride = entry.pose.stride()
			pose.values = entry.pose_values
			world.poses.append(pose)
	return world


func _folded(values: Variant) -> Variant:
	if values.size() > 1 and values.count(values[0]) == values.size():
		values.resize(1)
	return values


func _unfold(entry: Entry, channels: Array, count: int) -> void:
	for channel: Variant in channels.slice(0, 3):
		if channel.size() == 1:
			var value: Variant = channel[0]
			channel.resize(count)
			channel.fill(value)
	entry.positions.append_array(channels[0])
	entry.rotations.append_array(channels[1])
	entry.flags.append_array(channels[2])
	entry.last_pos = entry.positions[-1]
	entry.last_rot = entry.rotations[-1]
	entry.last_flags = entry.flags[-1]
	entry.pose_values.append_array(channels[3])


func _hold(entry: Entry) -> void:
	entry.positions.append(entry.last_pos)
	entry.rotations.append(entry.last_rot)
	entry.flags.append(entry.last_flags)
	_hold_pose(entry)


func _hold_pose(entry: Entry) -> void:
	if entry.pose == null:
		return
	var stride := entry.pose.stride()
	if entry.pose_values.size() >= stride:
		entry.pose_values.append_array(entry.pose_values.slice(entry.pose_values.size() - stride))
	else:
		entry.pose_values.resize(entry.pose_values.size() + stride)


func _changed_channels(entry: Entry) -> int:
	var p0 := WorldTrack.quantize_pos(entry.positions[0])
	var r0 := WorldTrack.quantize_rot(entry.rotations[0])
	var f0 := entry.flags[0]
	var ch := 0
	for i in range(1, _sample_count):
		if (ch & WorldTrack.CH_POS) == 0 and WorldTrack.quantize_pos(entry.positions[i]) != p0:
			ch |= WorldTrack.CH_POS
		if (ch & WorldTrack.CH_ROT) == 0 and WorldTrack.quantize_rot(entry.rotations[i]) != r0:
			ch |= WorldTrack.CH_ROT
		if (ch & WorldTrack.CH_FLAGS) == 0 and entry.flags[i] != f0:
			ch |= WorldTrack.CH_FLAGS
		if ch == (WorldTrack.CH_POS | WorldTrack.CH_ROT | WorldTrack.CH_FLAGS):
			break
	return ch


func _collect(level: Node) -> void:
	var tracks: Array[ReplayTrack] = []
	for node in level.get_tree().get_nodes_in_group(ReplayTrack.GROUP):
		if node is ReplayTrack and level.is_ancestor_of(node):
			tracks.append(node as ReplayTrack)
	tracks.sort_custom(func(a: ReplayTrack, b: ReplayTrack) -> bool: return b.is_greater_than(a))
	var seen: Dictionary = {}
	for source in tracks:
		_add_entry(level, source, seen)


func _find_source(path: String) -> ReplayTrack:
	if not is_instance_valid(_level):
		return null
	var node := _level.get_node_or_null(path)
	if node == null or node.is_queued_for_deletion() or not node.is_inside_tree():
		return null
	return ReplayTrack.find(node)


func _add_entry(level: Node, source: ReplayTrack, seen: Dictionary) -> void:
	var node := source.target()
	if node == null or seen.has(node.get_instance_id()) or node.is_queued_for_deletion():
		return
	var path := String(level.get_path_to(node))
	if path.contains("@"):
		return
	seen[node.get_instance_id()] = true
	var entry := Entry.new()
	entry.path = path
	_bind_entry(entry, source)
	_entries.append(entry)


func _bind_entry(entry: Entry, source: ReplayTrack) -> void:
	entry.source = source
	entry.always = source.always
	entry.pose = source.make_pose()
