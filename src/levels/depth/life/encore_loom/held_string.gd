class_name HeldString
extends Line2D
## From a finger on one plane down to a thing on the plane it is drawn on.

@export var finger: Node2D
@export var end: Node2D

@onready var _plane := get_viewport() as VistaPlane
@onready var _above := finger.get_viewport() as VistaPlane


func _process(_delta: float) -> void:
	set_point_position(0, to_local(_plane.behind(_above.in_front(finger.global_position))))
	set_point_position(1, to_local(end.global_position))
