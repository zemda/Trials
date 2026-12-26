class_name MountSurroundings
extends RefCounted

# what a chain can end at, one walk through the level for all mounts that ask in the same tick
static var _shared: MountSurroundings

var layers: Array[TileMapLayer] = []
var bodies: Array[CollisionObject2D] = []
var bounds: Array[Rect2] = []

var _tree: SceneTree
var _level: Node
var _blocking: Array[StringName]


static func of(level: Node, blocking: Array[StringName]) -> MountSurroundings:
	if _shared != null and _shared._level == level and _shared._blocking == blocking:
		return _shared
	_forget()
	_shared = MountSurroundings.new(level, blocking)
	# something else may run between two mounts and change the tree
	_shared._tree.node_added.connect(_forget)
	_shared._tree.node_removed.connect(_forget)
	_forget.call_deferred()
	return _shared


static func is_solid(body: CollisionObject2D) -> bool:
	return body is StaticBody2D or body is AnimatableBody2D


static func _forget(_node: Node = null) -> void:
	if _shared == null:
		return
	_shared._tree.node_added.disconnect(_forget)
	_shared._tree.node_removed.disconnect(_forget)
	_shared = null


func _init(level: Node, blocking: Array[StringName]) -> void:
	_tree = level.get_tree()
	_level = level
	_blocking = blocking
	layers.assign(level.find_children("*", "TileMapLayer", true, false))
	for body: CollisionObject2D in level.find_children("*", "CollisionObject2D", true, false):
		if is_solid(body) or blocking.any(body.is_in_group):
			bodies.append(body)
			bounds.append(ShapeBounds.of(body))
