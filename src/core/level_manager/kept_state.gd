class_name KeptState
extends RefCounted
## what a checkpoint keeps, the variables marked @export_storage in a level's nodes and in their helper objects
## a helper's variable is named "helper:variable", storables are left out since every respawn rebuilds them


class Marks:
	var stored := PackedStringArray()
	var objects := PackedStringArray()

	func is_empty() -> bool:
		return stored.is_empty() and objects.is_empty()


static var _marks: Dictionary[Script, Marks] = {}


## node path to its variables
static func capture(level: Node) -> Dictionary:
	var kept := {}
	_collect(level, level, kept)
	return kept


## one node's variables
static func of(node: Node) -> Dictionary:
	return _values_of(node, _marks_of(node.get_script()))


## what is not the same as in an earlier capture
static func changes_since(start: Dictionary, level: Node) -> Dictionary:
	var kept := capture(level)
	for path: String in start:
		if not kept.has(path):
			continue
		for variable: String in start[path]:
			if kept[path].get(variable) == start[path][variable]:
				kept[path].erase(variable)
		if kept[path].is_empty():
			kept.erase(path)
	return kept


static func apply(level: Node, kept: Dictionary) -> void:
	for path: String in kept:
		var node := level.get_node_or_null(path)
		# spawned during play, gone like after a death
		if node == null:
			continue
		for variable: String in kept[path]:
			node.set_indexed(variable, _copy(kept[path][variable]))


static func _collect(level: Node, parent: Node, kept: Dictionary) -> void:
	for node in parent.get_children():
		var script: Script = node.get_script()
		var is_leaf := node.get_child_count() == 0
		if script == null and is_leaf:
			continue
		# a generated name can be another node's the next time
		if node.name.contains("@") or node.is_in_group(LevelManager.STORABLE):
			continue
		if script != null and not _marks_of(script).is_empty():
			var values := _values_of(node, _marks_of(script))
			if not values.is_empty():
				kept[String(level.get_path_to(node))] = values
		if not is_leaf:
			_collect(level, node, kept)


static func _values_of(node: Node, marks: Marks) -> Dictionary:
	var values := {}
	for variable in marks.stored:
		values[variable] = _copy(node.get(variable))
	for variable in marks.objects:
		var helper := node.get(variable) as RefCounted
		if helper == null or helper.get_script() == null:
			continue
		for stored in _marks_of(helper.get_script()).stored:
			values[variable + ":" + stored] = _copy(helper.get(stored))
	return values


# arrays are shared, a later change would reach into the capture
static func _copy(value: Variant) -> Variant:
	return value.duplicate() if typeof(value) >= TYPE_DICTIONARY else value


static func _marks_of(script: Script) -> Marks:
	if _marks.has(script):
		return _marks[script]
	var marks := Marks.new()
	for property in script.get_script_property_list():
		var usage: int = property.usage
		if not usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		if usage & PROPERTY_USAGE_STORAGE and not usage & PROPERTY_USAGE_EDITOR:
			marks.stored.append(property.name)
		elif property.type == TYPE_OBJECT and not usage & PROPERTY_USAGE_STORAGE:
			marks.objects.append(property.name)
	_marks[script] = marks
	return marks
