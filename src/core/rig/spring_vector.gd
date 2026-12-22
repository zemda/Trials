class_name RigSpringVector
extends RefCounted
## the vector twin of spring.gd

var value := Vector2.ZERO
var velocity := Vector2.ZERO
var frequency := 4.0
var damping := 0.7

var _motion := Vector4.ZERO
var _hz := 0.0
var _ratio := 0.0
var _delta := 0.0


func _init(hz := 4.0, ratio := 0.7, start := Vector2.ZERO) -> void:
	frequency = hz
	damping = ratio
	value = start


func step(target: Vector2, delta: float, carried := Vector2.ZERO) -> Vector2:
	if frequency != _hz or damping != _ratio or delta != _delta:
		_motion = RigSpring.motion_over(frequency, damping, delta)
		_hz = frequency
		_ratio = damping
		_delta = delta
	var drive := carried / delta
	var offset := value - target + carried
	var rate := velocity - drive
	value = target + _motion.x * offset + _motion.y * rate
	velocity = drive + _motion.z * offset + _motion.w * rate
	return value


func snap(to: Vector2, speed := Vector2.ZERO) -> void:
	value = to
	velocity = speed
