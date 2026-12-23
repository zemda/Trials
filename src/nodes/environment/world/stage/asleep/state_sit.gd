extends RigMode

## all in cells
@export var sinks := 5.0
@export var feet: Array[Vector2] = [Vector2(9.0, 6.0), Vector2(8.0, 6.0)]
@export var hands: Array[Vector2] = [Vector2(4.5, 6.0), Vector2(-1.0, 7.0)]
@export var nods := Vector2(12.0, 30.0)
## rad
@export var bends := 0.16


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	var asleep := not input.aim.is_finite()
	intent.facing = steer_facing(input, intent.facing)
	intent.turn = 0.85
	intent.feet = RigIntent.Feet.FREE
	intent.crouch = sinks * RigPose.CELL
	intent.eyes_shut = asleep
	if asleep:
		intent.tilt = intent.facing * bends
		intent.look = body.spine.head + nods * Vector2(intent.facing, 1.0)
	for i in 2:
		intent.foot_targets[i] = feet[i] * RigPose.CELL
		place_hand(intent, body, i, hands[i])
