class_name RigReplayPose
extends ReplayPose

const ROT_SCALE: float = 512.0 / TAU
const SCALE_SCALE: float = 256.0
const FIELDS: int = 7

var _nodes: Array[Node2D] = []
var _copies: Array[Node2D] = []
var _shown := PackedInt32Array()
var _names: NameTable


func _init(rig: Node2D) -> void:
	_collect(rig)


func stride() -> int:
	return _nodes.size() * FIELDS


func write(row: PackedInt32Array, at: int, names: NameTable) -> void:
	for node in _nodes:
		row[at] = roundi(node.position.x * POS_SCALE)
		row[at + 1] = roundi(node.position.y * POS_SCALE)
		row[at + 2] = roundi(node.rotation * ROT_SCALE)
		row[at + 3] = roundi(node.scale.x * SCALE_SCALE)
		row[at + 4] = roundi(node.scale.y * SCALE_SCALE)
		var texture: Texture2D = (node as Sprite2D).texture if node is Sprite2D else null
		row[at + 5] = names.number_of(texture.resource_path if texture != null else "") << 1 | int(node.visible)
		row[at + 6] = node.modulate.to_rgba32()
		at += FIELDS


func build_copy(root: Node2D) -> void:
	_copies.clear()
	_shown = PackedInt32Array()
	_mirror(_nodes[0], root)


func apply(rows: PackedInt32Array, at: int, names: NameTable) -> void:
	# the numbers of its textures are other ones in the next part
	if names != _names:
		_names = names
		_shown = PackedInt32Array()
	var fresh := _shown.is_empty()
	_shown.resize(stride())
	for i in _copies.size():
		if fresh or not _is_shown(rows, at, i * FIELDS):
			_place(_copies[i], rows, at, names)
			for k in FIELDS:
				_shown[i * FIELDS + k] = rows[at + k]
		at += FIELDS


func _place(node: Node2D, rows: PackedInt32Array, at: int, names: NameTable) -> void:
	node.position = Vector2(rows[at], rows[at + 1]) / POS_SCALE
	node.rotation = rows[at + 2] / ROT_SCALE
	node.scale = Vector2(rows[at + 3], rows[at + 4]) / SCALE_SCALE
	node.visible = rows[at + 5] & 1 != 0
	if node is Sprite2D and rows[at + 5] > 1:
		(node as Sprite2D).texture = names.texture(rows[at + 5] >> 1)
	node.modulate = Color.hex(rows[at + 6] & 0xFFFFFFFF)


func _is_shown(rows: PackedInt32Array, at: int, shown_at: int) -> bool:
	for k in FIELDS:
		if rows[at + k] != _shown[shown_at + k]:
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
