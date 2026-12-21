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
## -1 a wall on the left, 1 on the right, 0 none.
var wall := 0.0
## Where the player is steering, -1 to 1.
var steer := 0.0
var aim := Vector2.ZERO

## The player state while it dashes, glides or slams, else empty.
var ability := &""

var on_rope := false
var rope_grip := Vector2.ZERO
## Unit vector from the grip up along the held rope.
var rope_up := Vector2.UP

var hook := Hook.NONE
var hook_from := Vector2.ZERO
## The next point the line runs to: the flying head, the first wrapped corner or the anchor.
var hook_to := Vector2.ZERO
var hauling := false

var dead := false
## Velocity the body is thrown with when it dies.
var death_push := Vector2.ZERO


func hook_direction() -> Vector2:
	return (hook_to - hook_from).normalized() if hook_to != hook_from else Vector2.UP
