class_name StandMark
extends ChalkMark
## Wants him to stand there.

## seconds
@export var stand := 0.3
## which way he has to look, 0 any
@export_range(-1, 1) var looks := 0

## the sign, it is drawn looking right
@export var eye: Sprite2D

var _stood := 0


func _ready() -> void:
	if eye != null:
		eye.flip_h = looks < 0


func is_content(player: Player) -> bool:
	var is_right := looks == 0 or player.animated_sprite_2d.flip_h == (looks < 0)
	_stood = _stood + 1 if is_right and holds(player) and is_zero_approx(player.velocity.x) else 0
	return _stood >= roundi(stand * Engine.physics_ticks_per_second)


func forget() -> void:
	_stood = 0
