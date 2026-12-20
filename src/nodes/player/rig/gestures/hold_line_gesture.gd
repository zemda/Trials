extends RefCounted
## Standing while the hook holds: the body leans back from the line and both hands pull on it.

const Intent := preload("res://core/rig/rig_intent.gd")
const MotionInput := preload("res://nodes/player/rig/motion_input.gd")
const Body := preload("res://nodes/player/rig/rig_body.gd")

const REACH := 3.0
const HAUL_LEAN := -2.0


func apply(intent: Intent, input: MotionInput, body: Body) -> void:
	if input.hook != MotionInput.Hook.ATTACHED or input.on_rope or not input.on_floor:
		return
	var line := input.hook_direction()
	for i in 2:
		intent.hands[i] = body.shoulders[i] + line * REACH
	intent.facing = signf(line.x) if line.x != 0.0 else intent.facing
	intent.lean = HAUL_LEAN
	intent.crouch = Body.PIXEL
