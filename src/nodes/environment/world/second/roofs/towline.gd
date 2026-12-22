extends Line2D

@export var load_node: Node2D
@export var held_at := Vector2.ZERO

func _process(_delta: float) -> void:
	var end := to_local(load_node.to_global(held_at))
	if points[1] != end:
		set_point_position(1, end)
