class_name HoldLineGesture
extends Node
## standing while the hook holds he leans back against the line on the front fist

## px along the line
@export var hold := 14.0
@export var lean := -3.0
@export var crouch := 2.1
## the other hand, cells
@export var balance := Vector2(-6.0, 4.5)


func apply(intent: RigIntent, input: MotionInput, body: RigBody) -> void:
	if input.hook != MotionInput.Hook.ATTACHED or input.on_rope or not input.on_floor:
		return
	var line := input.hook_direction()
	intent.facing = signf(line.x) if line.x != 0.0 else intent.facing
	intent.hands[0] = input.hook_from + line * minf(hold, input.hook_from.distance_to(input.hook_to) - ArmPair.FIST)
	intent.gripping[0] = 1
	RigMode.place_hand(intent, body, 1, balance)
	intent.arms_up = true
	intent.lean = lean
	intent.crouch = crouch
