extends "res://nodes/player/rig/modes/rig_mode.gd"
## Hanging from the hook line: held like a rope, the legs trail the swing.

const RopeMode := preload("res://nodes/player/rig/modes/state_rope.gd")
const TRAIL := 5.0


func pose(intent: Intent, input: MotionInput, _body: Body, _delta: float) -> void:
	if absf(input.velocity.x) > 20.0:
		intent.facing = signf(input.velocity.x)
	RopeMode.hold_line(intent, input, input.hook_from, input.hook_direction())
	RopeMode.trail_legs(intent, input, TRAIL)
