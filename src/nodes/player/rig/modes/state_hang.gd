extends "res://nodes/player/rig/modes/rig_mode.gd"
## Hanging from the hook line: hands up, the head leans along the line, the legs trail the swing.

const RopeMode := preload("res://nodes/player/rig/modes/state_rope.gd")
const TRAIL := 5.0


func pose(intent: Intent, input: MotionInput, body: Body, _delta: float) -> void:
	if absf(input.velocity.x) > 20.0:
		intent.facing = signf(input.velocity.x)
	intent.lean = input.hook_direction().x * intent.facing * Body.UNIT * 1.5
	RopeMode.raise_hands(intent, (body.shoulders[0] + body.shoulders[1]) * 0.5, input.hook_direction())
	RopeMode.trail_legs(intent, input, TRAIL)
