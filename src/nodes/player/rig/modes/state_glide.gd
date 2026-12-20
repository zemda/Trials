extends "res://nodes/player/rig/modes/rig_mode.gd"
## Gliding: arms out and down to the sides, legs together trailing behind, the whole figure swaying slowly.

const SWAY_RATE := 2.6
## hands from their shoulders in cells, mirrored for the far one
const HAND := Vector2(2.4, 1.2)

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func pose(intent: Intent, input: MotionInput, body: Body, delta: float) -> void:
	_time += delta
	intent.facing = steer_facing(input, intent.facing)
	var px := Body.PIXEL
	var sway := sin(_time * SWAY_RATE)
	intent.lean = (1.0 + sway * 0.5) * px
	intent.crouch = -sway * 0.3 * px
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = 6.0
	intent.foot_targets[0] = Vector2((-0.6 + 0.4 * sway) * px, 3.2 * px)
	intent.foot_targets[1] = Vector2((-1.6 - 0.4 * sway) * px, 3.0 * px)
	for i in 2:
		var side := spread(i, intent.turned)
		var hand := Vector2(HAND.x * side, HAND.y - 0.4 * sway * side)
		intent.hands[i] = body.shoulders[i] + hand * px * Vector2(intent.facing, 1.0)
	intent.hand_follow = 7.0
	intent.hand_bounce = 0.5
