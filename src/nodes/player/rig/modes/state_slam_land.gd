extends "res://nodes/player/rig/modes/rig_mode.gd"
## Slam landing: hard squash into the floor, arms thrown out for balance, then it eases back up.

const SQUASH := 2.0
const EASE_OUT := 0.25

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.body.land(600.0)


func pose(intent: Intent, input: MotionInput, body: Body, delta: float) -> void:
	_time += delta
	intent.facing = steer_facing(input, intent.facing)
	var px := Body.PIXEL
	intent.crouch = SQUASH * px * clampf(1.0 - _time / EASE_OUT, 0.0, 1.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		intent.hands[i] = body.shoulders[i] + Vector2(side * 3.0 * px * intent.facing, 0.5 * px)
	intent.hand_follow = 16.0
