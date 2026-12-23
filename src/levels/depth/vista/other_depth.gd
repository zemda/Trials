class_name OtherDepth
extends Node2D
## What hangs between two sheets of a vista: drawn on one of them, it moves as deep as the other.

@export_range(0.01, 1.0, 0.005) var near_scale := 0.5

@onready var _plane := get_viewport() as VistaPlane


func _process(_delta: float) -> void:
	position = _plane.view_center() * (_plane.near_scale - near_scale)
