class_name WorldTrackRecorder
extends RefCounted

enum Kind { GENERIC, SWITCH_BARRIER, PHASE_BLOCK, RAIL_SAW, STALACTITE }


class Entry:
	extends RefCounted
	var path: String
	var node: Node2D
	var kind: Kind = Kind.GENERIC
	var part: CanvasItem
	var flip_sprite: Sprite2D
	var flip_anim: AnimatedSprite2D
	var flip_rig: Node2D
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
	var seen: Dictionary = {}
	_collect(level, level, seen)


func sample() -> void:
	for entry in _entries:
		var node := entry.node
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
			var rebound := _level.get_node_or_null(entry.path) as Node2D if is_instance_valid(_level) else null
			if rebound != null and not rebound.is_queued_for_deletion() and rebound.is_inside_tree():
				_bind_entry(entry, rebound)
				node = rebound
			else:
				entry.last_flags &= ~WorldTrack.FLAG_VISIBLE
				entry.positions.append(entry.last_pos)
				entry.rotations.append(entry.last_rot)
				entry.flags.append(entry.last_flags)
				_hold_pose(entry)
				continue
		var pos := _read_pos(entry, node)
		var rot := _read_rot(entry, node)
		var fl := (WorldTrack.FLAG_VISIBLE if _read_visible(entry, node) else 0) | (WorldTrack.FLAG_FLIP if _read_flip(entry, node) else 0)
		entry.last_pos = pos
		entry.last_rot = rot
		entry.last_flags = fl
		entry.positions.append(pos)
		entry.rotations.append(rot)
		entry.flags.append(fl)
		if entry.pose != null:
			entry.pose_values.append_array(entry.pose.read(_textures))
	_sample_count += 1


func finish() -> WorldTrack:
	var world := WorldTrack.new()
	world.sample_count = _sample_count
	world.textures = _textures
	if _sample_count == 0:
		return world
	for entry in _entries:
		var channels := _changed_channels(entry)
		if channels == 0 and entry.pose == null:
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


func _collect(level: Node, node: Node, seen: Dictionary) -> void:
	if node != level:
		if node is Player or node.is_in_group("Player") or node is Rope or node is GuidePlayback or node is GhostPlayback:
			return
		var part := _compound_part(node)
		if part != null:
			_add_entry(level, part, seen)
			return
		if node is Node2D and _is_dynamic(node):
			_add_entry(level, node as Node2D, seen)
	for child in node.get_children():
		_collect(level, child, seen)


func _compound_part(node: Node) -> Node2D:
	if node is MovingPlatform:
		return node.get_node_or_null("base") as Node2D
	if node is RailHook:
		return node.get_node_or_null("Carriage") as Node2D
	if node is Pendulum:
		return node.get_node_or_null("Ball") as Node2D
	if node is RailSaw:
		return node.get_node_or_null("Blade") as Node2D
	if node is Crusher or node is Stalactite:
		return node.get_node_or_null("Body") as Node2D
	return null


func _is_dynamic(node: Node) -> bool:
	return (
		node.is_in_group("storable")
		or node.is_in_group("Enemies")
		or node.is_in_group("enemies")
		or node is Enemy
		or node is HookCrate
		or node is Plank
		or node is SwitchBarrier
		or node is PhaseBlock
		or node is Tide
		or node is Projectile
	)


func _add_entry(level: Node, node: Node2D, seen: Dictionary) -> void:
	var id := node.get_instance_id()
	if seen.has(id) or node.is_queued_for_deletion():
		return
	var path := String(level.get_path_to(node))
	if path.contains("@"):
		return
	seen[id] = true
	var entry := Entry.new()
	entry.path = path
	_bind_entry(entry, node)
	_entries.append(entry)


func _bind_entry(entry: Entry, node: Node2D) -> void:
	entry.node = node
	entry.kind = Kind.GENERIC
	entry.part = null
	entry.flip_sprite = null
	entry.flip_anim = null
	entry.flip_rig = null
	entry.pose = ReplayPose.for_node(node)
	if node is SwitchBarrier:
		entry.kind = Kind.SWITCH_BARRIER
	elif node is PhaseBlock:
		entry.kind = Kind.PHASE_BLOCK
	elif node.get_parent() is RailSaw:
		entry.kind = Kind.RAIL_SAW
		entry.part = node.get_node_or_null("Sprite2D") as CanvasItem
	elif node.get_parent() is Stalactite:
		entry.kind = Kind.STALACTITE
		entry.part = node.get_node_or_null("Sprite2D") as CanvasItem
	if node is Sprite2D:
		entry.flip_sprite = node as Sprite2D
	elif node is AnimatedSprite2D:
		entry.flip_anim = node as AnimatedSprite2D
	else:
		var sprite := node.get_node_or_null("Sprite2D")
		if sprite is Sprite2D:
			entry.flip_sprite = sprite as Sprite2D
		elif sprite is AnimatedSprite2D:
			entry.flip_anim = sprite as AnimatedSprite2D
		else:
			entry.flip_rig = node.get_node_or_null("Rig") as Node2D


static func _read_pos(entry: Entry, node: Node2D) -> Vector2:
	if entry.kind == Kind.SWITCH_BARRIER:
		return Vector2((node as SwitchBarrier).length_px(), 0.0)
	return node.global_position


static func _read_rot(entry: Entry, node: Node2D) -> float:
	if entry.kind == Kind.RAIL_SAW and is_instance_valid(entry.part):
		return (entry.part as Node2D).rotation
	return node.global_rotation


static func _read_visible(entry: Entry, node: Node2D) -> bool:
	if entry.kind == Kind.PHASE_BLOCK:
		return (node as PhaseBlock).is_solid()
	if entry.kind == Kind.STALACTITE and is_instance_valid(entry.part):
		return entry.part.visible
	return node.visible


static func _read_flip(entry: Entry, node: Node2D) -> bool:
	if entry.flip_sprite != null:
		return entry.flip_sprite.flip_h
	if entry.flip_anim != null:
		return entry.flip_anim.flip_h
	if entry.flip_rig != null:
		return entry.flip_rig.scale.x < 0.0
	return node.scale.x < 0.0
