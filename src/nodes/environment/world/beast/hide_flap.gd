class_name HideFlap
extends Sprite2D


func _ready() -> void:
	top_level = true
	visible = false


func lie_at(place: Vector2) -> void:
	global_position = place
	frame = 0
	visible = true
	reset_physics_interpolation()


func open(share: float) -> void:
	frame = roundi(share * (hframes - 1))


func shut() -> void:
	visible = false
