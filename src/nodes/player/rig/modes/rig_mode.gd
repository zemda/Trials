extends FSMState
## One way the figure holds itself. The rig decides which mode the body asks for; a mode may hold on a little longer.

const Intent := preload("res://core/rig/rig_intent.gd")
const MotionInput := preload("res://nodes/player/rig/motion_input.gd")
const Body := preload("res://nodes/player/rig/rig_body.gd")


func update(delta: float) -> void:
	pose(host.intent, host.input, host.body, delta)


func pose(_intent: Intent, _input: MotionInput, _body: Body, _delta: float) -> void:
	pass


func holds() -> bool:
	return false


func _transition() -> int:
	var wanted: StringName = host.wanted_mode()
	if wanted == state_name or holds():
		return states.NONE
	return states[wanted]


static func steer_facing(input: MotionInput, facing: float) -> float:
	if input.steer != 0.0:
		return signf(input.steer)
	return facing
