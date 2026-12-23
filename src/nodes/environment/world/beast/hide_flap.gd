class_name HideFlap
extends Sprite2D
## A slit in the hide something is drawn out of, its lips stand up while it comes.


func _ready() -> void:
	top_level = true
	visible = false


func lie_at(place: Vector2) -> void:
	global_position = place
	frame = 0
	visible = true
	reset_physics_interpolation()


## share from 0 to 1
func open(share: float) -> void:
	frame = roundi(share * (hframes - 1))


func shut() -> void:
	visible = false
