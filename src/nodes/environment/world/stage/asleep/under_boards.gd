class_name UnderBoards
extends Node2D

## whose material takes its light through the gaps
const GROUP := &"under_boards"


static func tell(tree: SceneTree, what: String, value: Variant) -> void:
	tree.call_group(GROUP, &"set_indexed", NodePath("material:shader_parameter/" + what), value)


func _process(_delta: float) -> void:
	tell(get_tree(), "stands", GameManager.get_player().global_position)
