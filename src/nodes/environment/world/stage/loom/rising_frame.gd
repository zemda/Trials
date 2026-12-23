class_name RisingFrame
extends CameraFrame
## Up here its picture goes along a little, so that he sees where the way ends.

## where he has to be for it, in the room
@export var above := Rect2()
## px
@export var rises := 48.0

@onready var _room := owner as Node2D


func _middle() -> Vector2:
	var is_up := above.has_point(_room.to_local(_player.global_position))
	return super() - Vector2(0.0, rises if is_up else 0.0)
