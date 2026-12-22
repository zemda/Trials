class_name Flap
extends StaticBody2D
## a door of a thrown house, it gives way only where it lies in a floor, and only downwards

@onready var _shape: CollisionShape2D = $Shape
@onready var _shut: CanvasItem = $Shut
@onready var _loose: Node2D = $Loose


func _ready() -> void:
	settle()


func lies() -> bool:
	return absf(global_transform.x.x) > 0.5


## its house has come to rest
func settle() -> void:
	var loose := lies()
	_shape.one_way_collision = loose
	_shape.global_rotation = PI if loose else global_rotation
	_shut.visible = not loose
	_loose.visible = loose
	_loose.global_rotation = 0.0
