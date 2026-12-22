extends RigMode
## tucked, the fists pulled in to the chest

## cells
@export var crouch := 3.0
@export var hands: Array[Vector2] = [Vector2(3.0, 2.0), Vector2(1.0, 2.0)]
@export var feet: Array[Vector2] = [Vector2(3.0, 2.0), Vector2(-1.0, 3.0)]


func pose(intent: RigIntent, input: MotionInput, body: RigBody, _delta: float) -> void:
	intent.facing = steer_facing(input, intent.facing)
	intent.crouch = crouch * RigPose.CELL
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 22.0
	intent.hand_follow = 22.0
	for i in 2:
		intent.foot_targets[i] = feet[i] * RigPose.CELL
		place_hand(intent, body, i, hands[i])
