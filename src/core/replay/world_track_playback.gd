class_name WorldTrackPlayback
extends RefCounted


class Binding:
	extends RefCounted
	var track: WorldTrack.Track
	var node: Node2D
	var part: CanvasItem
	var sprite: Node
	var rig: Node2D
	var snap_pos: Vector2
	var snap_rot: float
	var snap_visible: bool
	var snap_flip: bool
	var snap_scale_x: float
	var snap_extra_pos: Vector2
	var snap_length: float


var _bindings: Array[Binding] = []
var _active: bool = false


func setup(world: WorldTrack, level: Node) -> void:
	restore()
	if world == null or level == null or world.sample_count == 0:
		return
	for track in world.tracks:
		var node := level.get_node_or_null(track.path) as Node2D
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if node is Player or node.is_in_group("Player"):
			continue
		var binding := Binding.new()
		binding.track = track
		binding.node = node
		binding.snap_pos = node.global_position
		binding.snap_rot = node.global_rotation
		binding.snap_visible = node.visible
		binding.snap_scale_x = node.scale.x
		var parent := node.get_parent()
		if node is SwitchBarrier:
			binding.snap_length = (node as SwitchBarrier).length_px()
		elif node is Spider and (node as Spider).visual != null:
			binding.snap_extra_pos = (node as Spider).visual.global_position
		elif parent is RailSaw:
			var saw_sprite := node.get_node_or_null("Sprite2D") as Node2D
			if saw_sprite != null:
				binding.part = saw_sprite
				binding.snap_rot = saw_sprite.rotation
		elif parent is Stalactite:
			var rock_sprite := node.get_node_or_null("Sprite2D") as CanvasItem
			if rock_sprite != null:
				binding.part = rock_sprite
				binding.snap_visible = rock_sprite.visible
		else:
			_bind_flip(binding, node)
		_bindings.append(binding)
	_active = not _bindings.is_empty()


func apply(lo: int, hi: int, frac: float) -> void:
	if not _active:
		return
	for binding in _bindings:
		var node := binding.node
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var track := binding.track
		var fl_lo := track.flags_at(lo)
		var fl_hi := track.flags_at(hi)
		var vis_lo := (fl_lo & WorldTrack.FLAG_VISIBLE) != 0
		var vis_hi := (fl_hi & WorldTrack.FLAG_VISIBLE) != 0
		var p_lo := track.pos_at(lo)
		var p_hi := track.pos_at(hi)
		var interp := frac > 0.0 and vis_lo and vis_hi and p_lo.distance_to(p_hi) <= GhostPlayback.MAX_LERP_DISTANCE
		var pos := p_lo.lerp(p_hi, frac) if interp else p_lo
		var rot := lerp_angle(track.rot_at(lo), track.rot_at(hi), frac) if interp else track.rot_at(lo)
		var flip := (fl_lo & WorldTrack.FLAG_FLIP) != 0
		_apply_binding(binding, pos, rot, vis_lo, flip)


func restore() -> void:
	if not _active:
		return
	_active = false
	for binding in _bindings:
		var node := binding.node
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		var parent := node.get_parent()
		if node is SwitchBarrier:
			(node as SwitchBarrier).pose_length(binding.snap_length)
			node.visible = binding.snap_visible
			node.reset_physics_interpolation()
		elif node is PhaseBlock:
			(node as PhaseBlock).restore_visual()
			node.global_position = binding.snap_pos
			node.global_rotation = binding.snap_rot
			node.reset_physics_interpolation()
		else:
			node.global_position = binding.snap_pos
			if parent is RailSaw:
				if is_instance_valid(binding.part):
					(binding.part as Node2D).rotation = binding.snap_rot
					(binding.part as Node2D).reset_physics_interpolation()
			else:
				node.global_rotation = binding.snap_rot
			if parent is Stalactite:
				if is_instance_valid(binding.part):
					binding.part.visible = binding.snap_visible
			else:
				node.visible = binding.snap_visible
			if node is Spider and (node as Spider).visual != null:
				(node as Spider).visual.global_position = binding.snap_extra_pos
				(node as Spider).visual.reset_physics_interpolation()
			elif parent is Pendulum:
				(parent as Pendulum).sync_visual()
			_restore_flip(binding)
			node.reset_physics_interpolation()
	_bindings.clear()


func _apply_binding(binding: Binding, pos: Vector2, rot: float, vis: bool, flip: bool) -> void:
	var node := binding.node
	var track := binding.track
	var parent := node.get_parent()
	if node is SwitchBarrier:
		if (track.channels & WorldTrack.CH_POS) != 0:
			(node as SwitchBarrier).pose_length(pos.x)
		node.visible = vis
		node.reset_physics_interpolation()
		return
	if node is PhaseBlock:
		(node as PhaseBlock).pose_solid(vis)
		if (track.channels & WorldTrack.CH_POS) != 0:
			node.global_position = pos
		if (track.channels & WorldTrack.CH_ROT) != 0:
			node.global_rotation = rot
		node.reset_physics_interpolation()
		return
	var moved := false
	if (track.channels & WorldTrack.CH_POS) != 0:
		node.global_position = pos
		moved = true
		if node is Spider and (node as Spider).visual != null:
			(node as Spider).visual.global_position = binding.snap_extra_pos + (pos - binding.snap_pos)
			(node as Spider).visual.reset_physics_interpolation()
		elif parent is Pendulum:
			(parent as Pendulum).sync_visual()
	if (track.channels & WorldTrack.CH_ROT) != 0:
		if parent is RailSaw:
			if is_instance_valid(binding.part):
				(binding.part as Node2D).rotation = rot
				(binding.part as Node2D).reset_physics_interpolation()
		else:
			node.global_rotation = rot
			moved = true
	if parent is Stalactite:
		if is_instance_valid(binding.part):
			binding.part.visible = vis
	else:
		node.visible = vis
	if (track.channels & (WorldTrack.CH_POS | WorldTrack.CH_FLAGS)) != 0:
		_apply_flip(binding, flip)
	if moved:
		node.reset_physics_interpolation()


func _bind_flip(binding: Binding, node: Node2D) -> void:
	if node is Sprite2D:
		binding.sprite = node
		binding.snap_flip = (node as Sprite2D).flip_h
		return
	if node is AnimatedSprite2D:
		binding.sprite = node
		binding.snap_flip = (node as AnimatedSprite2D).flip_h
		return
	var sprite := node.get_node_or_null("Sprite2D")
	if sprite is Sprite2D:
		binding.sprite = sprite
		binding.snap_flip = (sprite as Sprite2D).flip_h
		return
	if sprite is AnimatedSprite2D:
		binding.sprite = sprite
		binding.snap_flip = (sprite as AnimatedSprite2D).flip_h
		return
	var rig := node.get_node_or_null("Rig") as Node2D
	if rig != null:
		binding.rig = rig
		binding.snap_scale_x = rig.scale.x


func _apply_flip(binding: Binding, flip: bool) -> void:
	if binding.sprite != null and is_instance_valid(binding.sprite):
		if binding.sprite is Sprite2D:
			(binding.sprite as Sprite2D).flip_h = flip
		elif binding.sprite is AnimatedSprite2D:
			(binding.sprite as AnimatedSprite2D).flip_h = flip
	elif binding.rig != null and is_instance_valid(binding.rig):
		var mag := absf(binding.snap_scale_x)
		binding.rig.scale.x = -mag if flip else mag
		binding.rig.reset_physics_interpolation()
	elif binding.part == null and (binding.track.channels & WorldTrack.CH_FLAGS) != 0:
		var mag := absf(binding.snap_scale_x)
		if mag > 0.0:
			binding.node.scale.x = -mag if flip else mag


func _restore_flip(binding: Binding) -> void:
	if binding.sprite != null and is_instance_valid(binding.sprite):
		if binding.sprite is Sprite2D:
			(binding.sprite as Sprite2D).flip_h = binding.snap_flip
		elif binding.sprite is AnimatedSprite2D:
			(binding.sprite as AnimatedSprite2D).flip_h = binding.snap_flip
	elif binding.rig != null and is_instance_valid(binding.rig):
		binding.rig.scale.x = binding.snap_scale_x
		binding.rig.reset_physics_interpolation()
	elif binding.part == null:
		binding.node.scale.x = binding.snap_scale_x
