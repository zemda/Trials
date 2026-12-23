class_name MotionInput
extends RefCounted

enum Hook { NONE, FLYING, ATTACHED }

var tick := 0
var position := Vector2.ZERO
var velocity := Vector2.ZERO
var acceleration := Vector2.ZERO
var on_floor := true
var flying := false
var wall := 0.0
var wall_face := NAN
var steer := 0.0
var aim := Vector2.ZERO

var ability := &""
var warding := false

var on_rope := false
var rope_grip := Vector2.ZERO
var rope_up := Vector2.UP
var climbed := 0.0
var tight := false

var hook := Hook.NONE
var hook_from := Vector2.ZERO
var hook_to := Vector2.ZERO
var line := PackedVector2Array()

var dead := false
var death_push := Vector2.ZERO

var _straight := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func hold_straight(from: Vector2, to: Vector2) -> void:
	_straight[0] = from
	_straight[1] = to
	line = _straight


func line_at(distance: float) -> Vector2:
	var left := distance
	for i in range(1, line.size()):
		var length := line[i - 1].distance_to(line[i])
		if left <= length and length > 0.0:
			return line[i - 1].lerp(line[i], left / length)
		left -= length
	return line_end()


func line_end() -> Vector2:
	return line[-1] if not line.is_empty() else position


func line_direction() -> Vector2:
	return rope_up if on_rope or tight else hook_direction()


func hook_direction() -> Vector2:
	return (hook_to - hook_from).normalized() if hook_to != hook_from else Vector2.UP
