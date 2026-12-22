class_name TurningReplayTrack
extends ReplayTrack
## A part that something above it turns to the other side.

@onready var _first := _is_mirrored()


func read_flip() -> bool:
	return _is_mirrored() != _first


func read_rot() -> float:
	return target().global_rotation + (PI if read_flip() else 0.0)


func _is_mirrored() -> bool:
	return target().global_transform.determinant() < 0.0
