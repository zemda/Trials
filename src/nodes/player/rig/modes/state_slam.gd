extends RigMode
## arms up beside the head, legs straight down and close together

## cells
@export var hands: Array[Vector2] = [Vector2(6.0, -5.0), Vector2(-6.0, -5.0)]
@export var feet: Array[Vector2] = [Vector2(1.8, 7.0), Vector2(-1.8, 6.4)]


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 20.0
	intent.hand_follow = 20.0
	intent.hand_damping = 0.2
	for i in 2:
		intent.foot_targets[i] = feet[i] * RigPose.CELL
		place_hand(intent, body, i, hands[i])
