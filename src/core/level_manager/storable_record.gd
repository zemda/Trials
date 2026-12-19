class_name StorableRecord
extends RefCounted
## a storable that walks off the spot it was placed on can define respawn_position() -> Vector2

var _scene_path: String
var _parent_path: NodePath
var _name: StringName
var _transform: Transform2D
var _values: Dictionary


static func capture(node: Node2D) -> StorableRecord:
	var record := StorableRecord.new()
	record._scene_path = node.scene_file_path
	record._parent_path = node.get_parent().get_path()
	record._name = node.name
	record._transform = node.transform
	record._transform.origin = _to_parent(node, _respawn_position(node))
	record._values = _exported_values(node)
	return record


func rebuild(level: Node) -> Node2D:
	var scene := load(_scene_path) as PackedScene
	if scene == null:
		return null
	var instance := scene.instantiate() as Node2D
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
	# the spider walks its own node off the spot it was placed on
	if node is Spider:
		return (node as Spider).home
	return node.global_position


static func _to_parent(node: Node2D, point: Vector2) -> Vector2:
	var parent := node.get_parent() as CanvasItem
	return parent.get_global_transform().affine_inverse() * point if parent else point


static func _exported_values(node: Node) -> Dictionary:
	var values := {}
	for property in node.get_property_list():
		var usage: int = property["usage"]
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE):
			continue
		var value: Variant = node.get(property["name"])
		if value is Node and (value == node or node.is_ancestor_of(value)):
			continue
		values[StringName(property["name"])] = value.duplicate(true) if value is Array or value is Dictionary else value
	return values
