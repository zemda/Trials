class_name HangingLid
extends Sprite2D
## half of a road that falls open, its origin is the end it hangs from

const DARK := Color(0.52, 0.36, 0.4)

## how far it falls, 90 is straight down
@export_range(0, 90, 1, "degrees") var falls := 78.0
## what is left of its length and its thickness while it hangs
@export var squeezed := Vector2(1.0, 0.5)

@onready var _side := signf(scale.x)
@onready var _height := position.y


func pose(open: float, shake: float) -> void:
	var fits := Vector2.ONE.lerp(squeezed, open)
	scale = Vector2(_side * fits.x, fits.y)
	rotation_degrees = _side * falls * open
	position.y = _height + shake
	modulate = Color.WHITE.lerp(DARK, open)
