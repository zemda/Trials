class_name MotionInput
extends RefCounted
## Everything the rig reads about the figure in one tick. A live player fills it, a recorded tape could fill it the same way.

enum Hook { NONE, FLYING, ATTACHED }

var tick := 0
var position := Vector2.ZERO
var velocity := Vector2.ZERO
var acceleration := Vector2.ZERO
var on_floor := true
## Moved by hand with its physics off, as in fly mode, so nothing it last touched holds it.
var flying := false
## -1 pressing on a wall on the left, 1 on the right, 0 none
var wall := 0.0
## x of that wall when the level cannot be asked for it, else NAN
var wall_face := NAN
## Where the player is steering, -1 to 1.
var steer := 0.0
var aim := Vector2.ZERO

## The player state while it dashes, glides or slams, else empty.
var ability := &""
var warding := false

var on_rope := false
var rope_grip := Vector2.ZERO
## Unit vector from the grip up along the held rope.
var rope_up := Vector2.UP
## px up the held rope this tick
var climbed := 0.0
## what he holds does not swing with him, he leans along it
var tight := false

var hook := Hook.NONE
var hook_from := Vector2.ZERO
## The next point the line runs to: the flying head, the first wrapped corner or the anchor.
var hook_to := Vector2.ZERO
## the held rope or hook line, from the body out
var line := PackedVector2Array()

var dead := false
## Velocity the body is thrown with when it dies.
var death_push := Vector2.ZERO

var _straight := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


## for a line of which only the direction is known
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
