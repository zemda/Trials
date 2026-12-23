class_name SeenFrom
extends Node2D

## where the middle of the view is while they are there
@export var views := Rect2()

@onready var _plane := get_viewport() as VistaPlane


func _process(_delta: float) -> void:
	visible = views.has_point(_plane.view_center())
