class_name GhostWorldPlayback
extends RefCounted

const MAX_LERP_DISTANCE_SQ: float = GhostPlayback.MAX_LERP_DISTANCE * GhostPlayback.MAX_LERP_DISTANCE
const Z_INDEX: int = -1


class Binding:
	extends RefCounted
	var track: WorldTrack.Track
	var source: ReplayTrack
	var result: GhostVisualCopy.Result
	var copy: Node2D
	var pose: ReplayPose
	var pose_track: PoseTrack
	var pose_sample: int = -1


var _world: WorldTrack
var _level: Node
var _owner: Node2D
var _container: Node2D
var _bindings: Array[Binding] = []


func setup(world: WorldTrack, level: Node, owner: Node2D) -> void:
	clear()
	_world = world
	_level = level
	_owner = owner
	_rebuild()


func clear() -> void:
	_bindings.clear()
	if _container != null and is_instance_valid(_container):
		var parent := _container.get_parent()
		if parent != null:
			parent.remove_child(_container)
		_container.free()
	_container = null


func rebuild() -> void:
	clear()
	_rebuild()


func hide_all() -> void:
	if _container != null and is_instance_valid(_container):
		_container.visible = false


func copy_count() -> int:
	return _bindings.size()


func container() -> Node2D:
	return _container


func copy_for(path: String) -> Node2D:
	for binding in _bindings:
		if binding.track.path == path:
			return binding.copy
	return null


func apply(lo: int, hi: int, frac: float) -> void:
	if _world == null or _world.sample_count == 0 or _world.tracks.is_empty():
		return
	if _container == null:
		_rebuild()
		if _container == null:
			return
	_container.visible = true
	var max_idx := _world.sample_count - 1
	var i_lo := mini(lo, max_idx)
	var i_hi := mini(hi, max_idx)
	for binding in _bindings:
		var track := binding.track
		var fl_lo := track.flags_at(i_lo)
		if (fl_lo & WorldTrack.FLAG_VISIBLE) == 0:
			binding.copy.visible = false
			continue
		var source := binding.source
		if not is_instance_valid(source) or not source.is_inside_tree():
			source = _rebind_source(binding)
		var p_lo := track.pos_at(i_lo)
		var pos := p_lo
		var rot := track.rot_at(i_lo)
		if frac > 0.0 and i_lo != i_hi:
			var fl_hi := track.flags_at(i_hi)
			if (fl_hi & WorldTrack.FLAG_VISIBLE) != 0:
				var p_hi := track.pos_at(i_hi)
				if p_lo.distance_squared_to(p_hi) <= MAX_LERP_DISTANCE_SQ:
					pos = p_lo.lerp(p_hi, frac)
					if (track.channels & WorldTrack.CH_ROT) != 0:
						rot = lerp_angle(rot, track.rot_at(i_hi), frac)
		if binding.pose != null:
			_apply_pose(binding, i_lo, pos)
			continue
		_apply_binding(binding, source, pos, rot, (fl_lo & WorldTrack.FLAG_FLIP) != 0)


func _rebuild() -> void:
	if _world == null or _level == null or _owner == null:
		return
	if not is_instance_valid(_level) or not is_instance_valid(_owner):
		return
	if _world.sample_count == 0 or _world.tracks.is_empty():
		return
	_container = Node2D.new()
	_container.name = "GhostWorld"
	_container.top_level = true
	_container.global_position = Vector2.ZERO
	_container.global_rotation = 0.0
	_container.scale = Vector2.ONE
	_container.z_index = Z_INDEX
	_container.z_as_relative = false
	_container.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_owner.add_child(_container)
	for track in _world.tracks:
		var source := _find_source(track.path)
		if source == null:
			continue
		var binding := _build_binding(source, track)
		if binding == null:
			continue
		_container.add_child(binding.copy)
		_bindings.append(binding)
	if _bindings.is_empty():
		clear()


func _build_binding(source: ReplayTrack, track: WorldTrack.Track) -> Binding:
	var binding := Binding.new()
	binding.track = track
	binding.source = source
	var copy_name := track.path.replace("/", "_")
	var pose := source.make_pose()
	if pose != null:
		var pose_track := _world.find_pose(track.path)
		if pose_track == null or pose_track.stride != pose.stride():
			return null
		binding.pose = pose
		binding.pose_track = pose_track
		binding.copy = GhostVisualCopy.new_root(copy_name)
		pose.build_copy(binding.copy)
		return binding
	binding.result = source.build_copy(copy_name)
	if binding.result == null:
		push_error("replay: %s has nothing to copy, give it a pose" % track.path)
		return null
	binding.copy = binding.result.root
	return binding


func _apply_pose(binding: Binding, sample: int, pos: Vector2) -> void:
	var copy := binding.copy
	copy.visible = true
	copy.global_position = pos
	if sample != binding.pose_sample and sample < binding.pose_track.sample_count():
		binding.pose_sample = sample
		binding.pose.apply(binding.pose_track.values, sample * binding.pose_track.stride, _world.textures)


func _find_source(path: String) -> ReplayTrack:
	if _level == null or not is_instance_valid(_level):
		return null
	var node := _level.get_node_or_null(path)
	if node == null or node.is_queued_for_deletion() or not node.is_inside_tree():
		return null
	return ReplayTrack.find(node)


func _rebind_source(binding: Binding) -> ReplayTrack:
	binding.source = _find_source(binding.track.path)
	return binding.source


func _apply_binding(binding: Binding, source: ReplayTrack, pos: Vector2, rot: float, flip: bool) -> void:
	if source != null and source.ghost_hidden(pos, rot):
		binding.copy.visible = false
		return
	binding.result.place(pos, rot, flip, (binding.track.channels & WorldTrack.CH_FLAGS) != 0)
