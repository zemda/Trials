extends "res://nodes/player/rig/modes/rig_mode.gd"
## Slam wind-up: crouched and tucked, fists pulled in to the chest.


func pose(intent: Intent, input: MotionInput, body: Body, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	var px := Body.PIXEL
	intent.crouch = 1.5 * px
	intent.feet = Intent.Feet.FREE
	intent.foot_follow = 22.0
	intent.foot_targets[0] = Vector2(1.5 * px, 1.0 * px)
	intent.foot_targets[1] = Vector2(-0.5 * px, 1.5 * px)
	for i in 2:
		intent.hands[i] = body.shoulders[i] + Vector2((1.5 - i) * px * intent.facing, 1.0 * px)
	intent.hand_follow = 22.0
