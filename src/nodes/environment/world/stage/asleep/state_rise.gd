extends RigMode

## s
@export var takes := 0.75
## cells it sits lower than it stands
@export var from := 5.0
## cells from the shoulder to the hand on the boards
@export var hand := Vector2(-5.0, 9.0)
## rad
@export var bends := 0.2
## part of the time that hand is needed
@export_range(0.0, 1.0) var pushes := 0.6

var _time := 0.0


func _enter() -> void:
	_time = 0.0


func pose(intent: RigIntent, input: MotionInput, body: RigBody, delta: float) -> void:
	_time = minf(_time + delta, takes)
	var done := _time / takes
	intent.facing = steer_facing(input, intent.facing)
	intent.turn = 0.85
	intent.crouch = from * RigPose.CELL * (1.0 - smoothstep(0.2, 1.0, done))
	intent.tilt = intent.facing * bends * sin(PI * done)
	if done < pushes:
		place_hand(intent, body, 1, hand)
