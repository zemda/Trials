class_name RigMode
extends FSMState
## one way the figure holds itself, the rig picks it from what the body does

## sideways speed that turns the figure without any steering (px/s)
const DRIFT := 30.0


func pose(_intent: RigIntent, _input: MotionInput, _body: RigBody, _delta: float) -> void:
	pass


static func steer_facing(input: MotionInput, facing: float) -> float:
	return signf(input.steer) if input.steer != 0.0 else facing


## cells from the shoulder, x towards where the figure faces
static func place_hand(intent: RigIntent, body: RigBody, i: int, cells: Vector2) -> void:
	intent.hands[i] = body.shoulder(intent, i) + cells * Vector2(intent.facing, 1.0) * RigPose.CELL
