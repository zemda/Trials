class_name HandWeed
extends Sprite2D
## hangs from the forearm and flies behind when the arm swings

const FALLS := 900.0
const AIR := 1.3
const JUMP := 90.0

## px toward the palm and from the elbow
@export var spot := Vector2(6.0, 74.0)
@export var loose := 1.5

var _swing := RigSpring.new(1.5, 0.22)


func _ready() -> void:
	_swing.frequency = loose


func hang(at: Vector2, delta: float) -> void:
	var speed := (at - position) / delta
	position = at
	if speed.length() * delta > JUMP:
		return
	_swing.step(Vector2.DOWN.angle_to(Vector2(0.0, FALLS) - speed * AIR), delta)
	rotation = _swing.value


func is_still() -> bool:
	return _swing.velocity == 0.0
