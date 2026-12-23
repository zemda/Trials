class_name CityStone
extends Sprite2D
## Somebody of stone who stands in another way each time the dark has had him for a while.

## it stands in another way now
signal turned

## the pictures it goes through, none: it always stands the same
@export var poses: PackedInt32Array
## it stays in the last of them, otherwise they go round
@export var ends := false
## how much nearer it comes each time, and how often
@export var step := Vector2.ZERO
@export_range(0, 9) var steps := 0
## how often the dark has to come before it is there, and before it is gone, 0: it stays
@export_range(0, 9) var comes := 0
@export_range(0, 9) var leaves := 0
## its middle, that is where the light has to fall
@export var heart := Vector2(0.0, -60.0)
## px round its middle
@export var girth := 40.0

var _times := 0


func _ready() -> void:
	visible = comes == 0


## too large to be gone while it turns
func is_giant() -> bool:
	return get_instance_shader_parameter(&"stays") == 1.0


func can_change() -> bool:
	return (poses.size() > 1 and not (ends and _times >= poses.size() - 1)) or _times < maxi(steps, maxi(comes, leaves))


func change() -> void:
	_times += 1
	if poses.size() > 1:
		frame = poses[mini(_times, poses.size() - 1) if ends else _times % poses.size()]
	if _times <= steps:
		position += step
	visible = _times >= comes and (leaves == 0 or _times < leaves)
	turned.emit()
