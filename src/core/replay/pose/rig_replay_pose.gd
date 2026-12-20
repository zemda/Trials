class_name RigReplayPose
extends ReplayPose

const ROT_SCALE: float = 1024.0
const SCALE_SCALE: float = 256.0
const FIELDS: int = 7

var _nodes: Array[Node2D] = []
var _copies: Array[Node2D] = []
var _shown := PackedInt32Array()


func _init(rig: Node2D) -> void:
	_collect(rig)


func stride() -> int:
	return _nodes.size() * FIELDS


func read(textures: TextureTable) -> PackedInt32Array:
	var values := PackedInt32Array()
	values.resize(stride())
	var at := 0
	for node in _nodes:
		values[at] = roundi(node.position.x * POS_SCALE)
		values[at + 1] = roundi(node.position.y * POS_SCALE)
		values[at + 2] = roundi(node.rotation * ROT_SCALE)
		values[at + 3] = roundi(node.scale.x * SCALE_SCALE)
		values[at + 4] = roundi(node.scale.y * SCALE_SCALE)
		var texture_id := 0
		if node is Sprite2D:
			texture_id = textures.id_of((node as Sprite2D).texture)
		values[at + 5] = (texture_id << 1) | int(node.visible)
		values[at + 6] = node.modulate.to_rgba32()
		at += FIELDS
	return values


func build_copy(root: Node2D) -> void:
	_copies.clear()
	_shown = PackedInt32Array()
	_mirror(_nodes[0], root)


func apply(values: PackedInt32Array, offset: int, textures: TextureTable) -> void:
	var fresh := _shown.is_empty()
	var at := offset
	for i in _copies.size():
		var shown_at := i * FIELDS
		if not fresh and _same_as_shown(values, at, shown_at):
			at += FIELDS
			continue
		var node := _copies[i]
		node.position = Vector2(values[at], values[at + 1]) / POS_SCALE
		node.rotation = values[at + 2] / ROT_SCALE
		node.scale = Vector2(values[at + 3], values[at + 4]) / SCALE_SCALE
		var flags := values[at + 5]
		node.visible = (flags & 1) != 0
		if node is Sprite2D and flags > 1:
			(node as Sprite2D).texture = textures.texture(flags >> 1)
		node.modulate = Color.hex(values[at + 6] & 0xFFFFFFFF)
		at += FIELDS
	_shown = values.slice(offset, offset + stride())


func _same_as_shown(values: PackedInt32Array, at: int, shown_at: int) -> bool:
	for k in FIELDS:
		if values[at + k] != _shown[shown_at + k]:
			return false
	return true


func _collect(node: Node2D) -> void:
	_nodes.append(node)
	for child in node.get_children():
		if child is Node2D and not child is Marker2D:
			_collect(child as Node2D)


func _mirror(source: Node2D, parent: Node2D) -> void:
	var node := GhostVisualCopy.copy_node(source, source.transform, parent) as Node2D
	if node == null:
		node = Node2D.new()
		node.transform = source.transform
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(node)
	_copies.append(node)
	for child in source.get_children():
		if child is Node2D and not child is Marker2D:
			_mirror(child as Node2D, node)
