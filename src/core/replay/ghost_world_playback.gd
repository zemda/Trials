class_name GhostWorldPlayback
extends RefCounted

enum Kind { GENERIC, SWITCH_BARRIER, PHASE_BLOCK, RAIL_SAW, STALACTITE }

const HIDE_POS_SQ: float = 4.0
const HIDE_POS_PX: float = 2.0
const HIDE_ROT: float = deg_to_rad(1.0)
const MAX_LERP_DISTANCE_SQ: float = GhostPlayback.MAX_LERP_DISTANCE * GhostPlayback.MAX_LERP_DISTANCE
const Z_INDEX: int = -1


class Binding:
	extends RefCounted
	var track: WorldTrack.Track
	var kind: Kind = Kind.GENERIC
	var real_node: Node2D
	var real_part: CanvasItem
	var copy: Node2D
	var rot_target: Node2D
	var flip_sprite: Sprite2D
	var flip_anim: AnimatedSprite2D
	var base_scale_x: float = 1.0
	var barrier_body: Sprite2D
	var barrier_lip: Sprite2D
	var barrier_dir: int = 0
	var barrier_across: int = 16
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
		var real := binding.real_node
		if real == null or not is_instance_valid(real) or not real.is_inside_tree():
			real = _rebind_real(binding)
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
		_apply_binding(binding, real, pos, rot, (fl_lo & WorldTrack.FLAG_FLIP) != 0)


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
		var real := _level.get_node_or_null(track.path) as Node2D
		if real == null or not is_instance_valid(real) or real.is_queued_for_deletion():
			continue
		var binding := _build_binding(real, track)
		if binding == null:
			continue
		_container.add_child(binding.copy)
		_bindings.append(binding)
	if _bindings.is_empty():
		clear()


func _build_binding(real: Node2D, track: WorldTrack.Track) -> Binding:
	if real is Player or real.is_in_group("Player"):
		return null
	var pose := ReplayPose.for_node(real)
	if pose != null:
		return _build_pose_binding(real, track, pose)
	var binding := Binding.new()
	binding.track = track
	binding.real_node = real
	var rot_src: Node = null
	if real is SwitchBarrier:
		binding.kind = Kind.SWITCH_BARRIER
		var barrier := real as SwitchBarrier
		binding.barrier_dir = barrier.direction
		binding.barrier_across = barrier.thickness if barrier.thickness > 0 else maxi(1, barrier.width) * 16
	elif real is PhaseBlock:
		binding.kind = Kind.PHASE_BLOCK
	elif real.get_parent() is RailSaw:
		binding.kind = Kind.RAIL_SAW
		binding.real_part = real.get_node_or_null("Sprite2D") as CanvasItem
		rot_src = binding.real_part
	elif real.get_parent() is Stalactite:
		binding.kind = Kind.STALACTITE
		binding.real_part = real.get_node_or_null("Sprite2D") as CanvasItem
	var built := GhostVisualCopy.build(real, track.path.replace("/", "_"), rot_src)
	if built == null:
		return null
	binding.copy = built.root
	binding.rot_target = built.rot_target
	binding.flip_sprite = built.flip_sprite
	binding.flip_anim = built.flip_anim
	binding.base_scale_x = built.base_scale_x
	binding.barrier_body = built.barrier_body
	binding.barrier_lip = built.barrier_lip
	return binding


func _build_pose_binding(real: Node2D, track: WorldTrack.Track, pose: ReplayPose) -> Binding:
	var pose_track := _world.find_pose(track.path)
	if pose_track == null or pose_track.stride != pose.stride():
		return null
	var binding := Binding.new()
	binding.track = track
	binding.real_node = real
	binding.pose = pose
	binding.pose_track = pose_track
	binding.copy = GhostVisualCopy.new_root(track.path.replace("/", "_"))
	pose.build_copy(binding.copy)
	return binding


func _apply_pose(binding: Binding, sample: int, pos: Vector2) -> void:
	var copy := binding.copy
	copy.visible = true
	copy.global_position = pos
	if sample != binding.pose_sample and sample < binding.pose_track.sample_count():
		binding.pose_sample = sample
		binding.pose.apply(binding.pose_track.values, sample * binding.pose_track.stride, _world.textures)


func _rebind_real(binding: Binding) -> Node2D:
	if _level == null or not is_instance_valid(_level):
		binding.real_node = null
		binding.real_part = null
		return null
	var node := _level.get_node_or_null(binding.track.path) as Node2D
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		binding.real_node = null
		binding.real_part = null
		return null
	binding.real_node = node
	if binding.kind == Kind.RAIL_SAW or binding.kind == Kind.STALACTITE:
		binding.real_part = node.get_node_or_null("Sprite2D") as CanvasItem
	return node


func _apply_binding(binding: Binding, real: Node2D, pos: Vector2, rot: float, flip: bool) -> void:
	var copy := binding.copy
	if binding.kind == Kind.SWITCH_BARRIER:
		_apply_barrier(binding, real, pos.x)
		return
	if binding.kind == Kind.PHASE_BLOCK:
		if real != null and (real as PhaseBlock).is_solid():
			copy.visible = false
			return
		copy.visible = true
		copy.global_position = pos
		copy.global_rotation = rot
		return
	if real != null:
		var real_vis := binding.real_part.visible if (binding.kind == Kind.STALACTITE and is_instance_valid(binding.real_part)) else real.visible
		if real_vis:
			var real_rot := (binding.real_part as Node2D).rotation if (binding.kind == Kind.RAIL_SAW and is_instance_valid(binding.real_part)) else real.global_rotation
			if pos.distance_squared_to(real.global_position) <= HIDE_POS_SQ and absf(angle_difference(rot, real_rot)) <= HIDE_ROT:
				copy.visible = false
				return
	copy.visible = true
	copy.global_position = pos
	if binding.kind == Kind.RAIL_SAW:
		if is_instance_valid(binding.rot_target):
			binding.rot_target.rotation = rot
	else:
		copy.global_rotation = rot
	if (binding.track.channels & WorldTrack.CH_FLAGS) != 0:
		if binding.flip_sprite != null:
			binding.flip_sprite.flip_h = flip
		elif binding.flip_anim != null:
			binding.flip_anim.flip_h = flip
		elif binding.base_scale_x > 0.0:
			copy.scale.x = -binding.base_scale_x if flip else binding.base_scale_x


func _apply_barrier(binding: Binding, real: Node2D, px: float) -> void:
	if px <= 0.5:
		binding.copy.visible = false
		return
	if real != null and real.visible and absf(px - (real as SwitchBarrier).length_px()) <= HIDE_POS_PX:
		binding.copy.visible = false
		return
	var dir := binding.barrier_dir
	var across := binding.barrier_across
	var rect: Rect2
	match dir:
		SwitchBarrier.Dir.RIGHT:
			rect = Rect2(0, 0, px, across)
		SwitchBarrier.Dir.UP:
			rect = Rect2(0, 16.0 - px, across, px)
		SwitchBarrier.Dir.LEFT:
			rect = Rect2(16.0 - px, 0, px, across)
		_:
			rect = Rect2(0, 0, across, px)
	var phase := Vector2.ZERO
	if dir == SwitchBarrier.Dir.UP:
		phase.y = fposmod(-rect.size.y, 16.0)
	elif dir == SwitchBarrier.Dir.LEFT:
		phase.x = fposmod(-rect.size.x, 16.0)
	binding.barrier_body.position = rect.position
	binding.barrier_body.region_rect = Rect2(phase, rect.size)
	if binding.barrier_lip != null:
		var lip_size := Vector2(rect.size.x, 2.0) if dir % 2 == 0 else Vector2(2.0, rect.size.y)
		var lip_pos := rect.position
		if dir == SwitchBarrier.Dir.DOWN:
			lip_pos = Vector2(0, rect.end.y - 2.0)
		elif dir == SwitchBarrier.Dir.RIGHT:
			lip_pos = Vector2(rect.end.x - 2.0, 0)
		binding.barrier_lip.position = lip_pos
		binding.barrier_lip.region_rect = Rect2(Vector2.ZERO, lip_size)
	binding.copy.visible = true
