class_name PhaseBinding
extends Node
## decides which phase blocks are solid, a block asks for the binding of its binding_script

const GROUP := &"phase_bindings"


static func attach(block: PhaseBlock) -> void:
	var existing := _find(block.get_tree(), block.binding_script)
	if existing != null:
		existing.register(block)
	elif block.get_parent() != null:
		_create_for.call_deferred(block.get_tree(), block.binding_script, weakref(block.get_parent()))


static func _find(tree: SceneTree, script: GDScript) -> PhaseBinding:
	for node in tree.get_nodes_in_group(GROUP):
		if node.get_script() == script and not node.is_queued_for_deletion():
			return node
	return null


static func _create_for(tree: SceneTree, script: GDScript, parent_ref: WeakRef) -> void:
	var parent := parent_ref.get_ref() as Node
	if parent == null or not parent.is_inside_tree() or _find(tree, script) != null:
		return
	var created: PhaseBinding = script.new()
	created.name = script.get_global_name()
	parent.add_child(created)


func _init() -> void:
	add_to_group(GROUP)


func register(_block: PhaseBlock) -> void:
	pass


func register_existing() -> void:
	for node in get_tree().get_nodes_in_group(PhaseBlock.GROUP):
		if node.binding_script == get_script():
			register(node)
