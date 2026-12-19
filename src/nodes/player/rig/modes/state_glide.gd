extends "res://nodes/player/rig/modes/rig_mode.gd"
## Gliding: arms spread wide and a little raised, legs trailing behind, the whole figure swaying slowly.

const SWAY_RATE := 2.6
const SPREAD := 4.0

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
	intent.foot_targets[0] = Vector2((-1.5 + sway) * px, 3.2 * px)
	intent.foot_targets[1] = Vector2((-2.5 - sway) * px, 3.0 * px)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var lift := -(1.2 + 0.6 * sway * side) * px
		intent.hands[i] = body.shoulders[i] + Vector2(side * SPREAD * px * intent.facing, lift)
	intent.hand_follow = 7.0
	intent.hand_bounce = 0.5
