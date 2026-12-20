extends RefCounted
## Standing while the hook holds: the body leans back from the line and both fists pull on it where it leaves the body.

const Intent := preload("res://core/rig/rig_intent.gd")
const MotionInput := preload("res://nodes/player/rig/motion_input.gd")
const Body := preload("res://nodes/player/rig/rig_body.gd")

## where the fists hold, in px along the line from where it starts, near fist first
const HOLD: Array[float] = [12.0, 16.0]
const HAUL_LEAN := -2.0


func apply(intent: Intent, input: MotionInput, body: Body) -> void:
	if input.hook != MotionInput.Hook.ATTACHED or input.on_rope or not input.on_floor:
		return
	var line := input.hook_direction()
	for i in 2:
		intent.hands[i] = input.hook_from + line * HOLD[i]
		intent.gripping[i] = 1
	intent.facing = signf(line.x) if line.x != 0.0 else intent.facing
	intent.lean = HAUL_LEAN
	intent.crouch = Body.PIXEL
