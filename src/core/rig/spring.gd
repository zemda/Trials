class_name RigSpring
extends RefCounted
## a damped spring on one number, solved exactly so it swings the same at any tick rate

## closer and slower than this it stands still
const STILL := 0.0001

var value := 0.0
var velocity := 0.0
## Hz
var frequency := 4.0
## 1 settles without overshoot, lower values wobble.
var damping := 0.7

var _motion := Vector4.ZERO
## what the motion was solved for
var _hz := 0.0
var _ratio := 0.0
var _delta := 0.0


func _init(hz := 4.0, ratio := 0.7, start := 0.0) -> void:
	frequency = hz
	damping = ratio
	value = start


## carried is how far the target itself was taken this tick, the spring goes along and only lags when that changes
func step(target: float, delta: float, carried := 0.0) -> float:
	if value == target and velocity == 0.0 and carried == 0.0:
		return value
	if frequency != _hz or damping != _ratio or delta != _delta:
		_motion = motion_over(frequency, damping, delta)
		_hz = frequency
		_ratio = damping
		_delta = delta
	var drive := carried / delta
	var offset := value - target + carried
	var rate := velocity - drive
	value = target + _motion.x * offset + _motion.y * rate
	velocity = drive + _motion.z * offset + _motion.w * rate
	if absf(value - target) < STILL and absf(velocity) < STILL:
		snap(target)
	return value


func snap(to: float) -> void:
	value = to
	velocity = 0.0


## next offset = x * offset + y * rate, next rate = z * offset + w * rate
static func motion_over(hz: float, ratio: float, delta: float) -> Vector4:
	var omega := TAU * hz
	var drag := minf(ratio, 0.999) * omega
	var turn := sqrt(omega * omega - drag * drag)
	var fade := exp(-drag * delta)
	var across := sin(turn * delta) / turn
	var along := cos(turn * delta)
	return Vector4(along + drag * across, across, -omega * omega * across, along - drag * across) * fade
