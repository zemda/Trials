class_name StorableRecord
extends RefCounted
## a storable that walks off its spot can define respawn_position() -> Vector2

static var _stored: Dictionary[Script, Array] = {}

var _scene: PackedScene
var _parent_path: NodePath
var _name: StringName
var _transform: Transform2D
var _values: Dictionary


static func capture(node: Node2D) -> StorableRecord:
	var record := StorableRecord.new()
	record._scene = load(node.scene_file_path)
	record._parent_path = node.get_parent().get_path()
	record._name = node.name
	record._transform = node.transform
	record._transform.origin = _to_parent(node, _respawn_position(node))
	record._values = _exported_values(node)
	return record


func rebuild(level: Node) -> Node2D:
	if _scene == null:
		return null
	var instance := _scene.instantiate() as Node2D
	instance.name = _name
	instance.transform = _transform
	for property: StringName in _values:
		instance.set(property, _values[property])
	var parent := level.get_node_or_null(_parent_path)
	(parent if parent else level).add_child(instance)
	instance.reset_physics_interpolation()
	return instance


static func _respawn_position(node: Node2D) -> Vector2:
	if node.has_method(&"respawn_position"):
		return node.call(&"respawn_position")
	return node.global_position


static func _to_parent(node: Node2D, point: Vector2) -> Vector2:
	var parent := node.get_parent() as CanvasItem
	return parent.get_global_transform().affine_inverse() * point if parent else point


static func _exported_values(node: Node) -> Dictionary:
	var values := {}
	for property: StringName in _stored_names(node):
		var value: Variant = node.get(property)
		if value is Node and (value == node or node.is_ancestor_of(value)):
			continue
		values[property] = value.duplicate(true) if value is Array or value is Dictionary else value
	return values


static func _stored_names(node: Node) -> Array[StringName]:
	var script: Script = node.get_script()
	if _stored.has(script):
		return _stored[script]
	var names: Array[StringName] = []
	for property in node.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			names.append(StringName(property["name"]))
	_stored[script] = names
	return names
