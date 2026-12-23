class_name RisingFrame
extends CameraFrame
## Up here its picture goes along a little, so that he sees where the way ends.

## where he has to be for it, in the room
@export var above := Rect2()
## px
@export var rises := 48.0
@export var rises_in := 1.1

var _risen := 0.0

@onready var _room := owner as Node2D


func reset() -> void:
	super()
	_risen = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if not _held or _share < 1.0:
		_risen = 0.0
		return
	var is_up := above.has_point(_room.to_local(_player.global_position))
	var before := _risen
	_risen = move_toward(_risen, 1.0 if is_up else 0.0, delta / rises_in)
	if _risen == before:
		return
	var half := (_player.camera.get_viewport_rect().size / _player.camera.zoom).max(Vector2(picture) * TILE) * 0.5
	var at := global_position + middle - Vector2(0.0, rises * smoothstep(0.0, 1.0, _risen))
	var corner := Vector2i((at - half).floor())
	_limit(Rect2i(corner, Vector2i((at + half).ceil()) - corner))
