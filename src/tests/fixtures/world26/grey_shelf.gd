extends "res://tests/fixtures/world22/grey_box.gd"
## he comes up through it


func _ready() -> void:
	super()
	(get_child(-1) as CollisionShape2D).one_way_collision = true
	collision_layer = 64
