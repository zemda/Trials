class_name RigMode
extends FSMState
## One way the figure holds itself. The rig decides which mode the body asks for; a mode may hold on a little longer.


## sideways speed that turns the figure without any steering (px/s)
const DRIFT := 30.0


func update(delta: float) -> void:
	host.intent.turned = sideways(host.input)
	pose(host.intent, host.input, host.body, delta)


func pose(_intent: RigIntent, _input: MotionInput, _body: RigBody, _delta: float) -> void:
	pass


func holds() -> bool:
	return false


func _transition() -> int:
	var wanted: StringName = host.wanted_mode()
	if wanted == state_name or holds():
		return states.NONE
	return states[wanted]


static func sideways(input: MotionInput) -> bool:
	return input.steer != 0.0 or absf(input.velocity.x) > DRIFT


## Which way arm i spreads from the body. Facing us each arm goes to its own side, side-on the near arm goes
## back and the far one forward, where both show past the chest.
static func spread(i: int, turned: bool) -> float:
	return 1.0 if (i == 0) != turned else -1.0


## Arm i takes a drawn shape: facing us each arm on its own side, side-on both forward.
static func place_arm(intent: RigIntent, body: RigBody, i: int, shape: PackedVector2Array) -> void:
	var forward := intent.facing if intent.turned else (1.0 if i == 0 else -1.0) * intent.facing
	intent.arm_shapes[i] = shape
	intent.hands[i] = body.shoulders[i] + Vector2(shape[1].x * forward, shape[1].y) * RigBody.PIXEL


static func steer_facing(input: MotionInput, facing: float) -> float:
	if input.steer != 0.0:
		return signf(input.steer)
	return facing
