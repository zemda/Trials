class_name FoldedSets
extends Node2D
## under each bill stands the set of its level

## of one picture of fold_shape
const SIZE := Vector2(80.0, 128.0)

@export var bills: BillRow
@export var folded: PackedScene


func _ready() -> void:
	for bill in bills.hung():
		var stands: Sprite2D = folded.instantiate()
		var luck := hash(get_child_count()) % 97 / 97.0
		stands.texture = bill.painted()
		stands.scale = SIZE / stands.texture.get_size()
		stands.position = Vector2(bill.global_position.x + 4.0 * luck - 2.0, 5.0 * luck)
		stands.flip_h = luck > 0.5
		stands.set_instance_shader_parameter(&"fold", float(get_child_count() % 2))
		add_child(stands)
