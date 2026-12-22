extends RigMode
## pulled up by the back, head and limbs hang from it

@export var tilt := 0.75
@export var hands: Array[Vector2] = [Vector2(4.6, 7.4), Vector2(1.6, 8.6)]
@export var feet: Array[Vector2] = [Vector2(0.6, 9.4), Vector2(-2.6, 9.0)]
## the legs row in the air (cells, rad/s)
@export var kick := 1.7
@export var kick_speed := 13.0

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_time += delta
	var hung := smoothstep(0.0, 0.18, _time)
	intent.tilt = tilt * hung * intent.facing
	intent.look = input.position + Vector2(intent.facing * 20.0, -90.0)
	intent.feet = RigIntent.Feet.FREE
	intent.foot_follow = 3.2
	intent.foot_damping = 0.4
	intent.hand_follow = 4.0
	for i in 2:
		var row := kick * sin(_time * kick_speed + PI * i)
		intent.foot_targets[i] = (feet[i] + Vector2(row, 0.0)) * RigPose.CELL
		place_hand(intent, body, i, hands[i] + Vector2(-row * 0.6, 0.0))
