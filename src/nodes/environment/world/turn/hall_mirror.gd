class_name HallMirror
extends RefCounted

var frames: Array[Rect2] = []

var flip: Transform2D

var over: bool:
	get:
		return is_copy(_player.global_position)

var _player: Node2D


func _init(sum: float, parts: Array[Rect2], player: Node2D) -> void:
	flip = Transform2D(Vector2.RIGHT, Vector2.UP, Vector2(0.0, sum))
	frames = parts
	_player = player


func picture() -> Transform2D:
	return flip if over else Transform2D.IDENTITY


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
