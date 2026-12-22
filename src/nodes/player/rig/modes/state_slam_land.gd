extends RigMode
## squashed into the floor with the arms thrown out, then it eases back up

## cells
@export var squash := 4.0
@export var hands: Array[Vector2] = [Vector2(6.0, 1.0), Vector2(-6.0, 1.0)]
@export var ease_out := 0.25

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_time += delta
	intent.facing = steer_facing(input, intent.facing)
	intent.crouch = squash * RigPose.CELL * clampf(1.0 - _time / ease_out, 0.0, 1.0)
	intent.hand_follow = 16.0
	for i in 2:
		place_hand(intent, body, i, hands[i])
