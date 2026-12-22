class_name HallMirror
extends RefCounted
## A hall that turns over exists a second time below the level, upside down. The picture is always the upright one.

## what the camera may show of the upright level, one frame per part
var frames: Array[Rect2] = []

## from a spot in one hall to the same spot in the other, both ways
var flip: Transform2D

## the player is in the copy, where down is up in the picture
var over: bool:
	get:
		return is_copy(_player.global_position)

var _player: Node2D


func _init(sum: float, parts: Array[Rect2], player: Node2D) -> void:
	flip = Transform2D(Vector2.RIGHT, Vector2.UP, Vector2(0.0, sum))
	frames = parts
	_player = player


## from the hall the player is in to the upright one and back
func picture() -> Transform2D:
	return flip if over else Transform2D.IDENTITY


## where the player is in the upright picture
func upright() -> Vector2:
	return picture() * _player.global_position


func is_copy(point: Vector2) -> bool:
	return point.y > flip.origin.y * 0.5


func frame_at(point: Vector2) -> Rect2:
	for frame in frames:
		if frame.has_point(point):
			return frame
	return Rect2()


func shares_frame(point: Vector2) -> bool:
	return frame_at(upright()).has_point(flip * point if is_copy(point) else point)
