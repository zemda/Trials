class_name TossGesture
extends Node
## the ground jolts under him, only the figure leaves it

## of the speed he comes down with
@export var knees_give := 1.7

var _up := 0.0
var _speed := 0.0


func start(speed: float) -> void:
	_speed = maxf(_speed, speed)


func stop() -> void:
	_up = 0.0
	_speed = 0.0


func apply(input: MotionInput, body: RigBody, delta: float) -> void:
	if _up == 0.0 and _speed <= 0.0:
		return
	_up += _speed * delta
	_speed -= RigBody.GRAVITY * delta
	if _up > 0.0:
		body.pose.carry(Vector2(0.0, -_up))
		body.pose.planted.fill(0)
		return
	if input.on_floor:
		body.spine.fall(-_speed * knees_give)
	stop()
