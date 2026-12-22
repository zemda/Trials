class_name RigMass
extends RefCounted
## a weight on a spring with its own limits, x across and y up

var value := Vector2.ZERO
var velocity := Vector2.ZERO

var _hz := Vector2.ONE
var _damping := Vector2.ONE
var _low := Vector2.ZERO
var _high := Vector2.ZERO
var _delta := 0.0
## RigSpring.motion_over() for both axes
var _offset_kept := Vector2.ZERO
var _offset_from_rate := Vector2.ZERO
var _rate_from_offset := Vector2.ZERO
var _rate_kept := Vector2.ZERO


func _init(hz: Vector2, damping: Vector2, limits: Rect2) -> void:
	_hz = hz
	_damping = damping
	_low = limits.position
	_high = limits.end


func snap(place: Vector2) -> Vector2:
	value = place
	velocity = Vector2.ZERO
	return place


## lowest is a nearer limit downwards for this tick
func step(place: Vector2, delta: float, carried: Vector2, lowest := INF) -> Vector2:
	if delta != _delta:
		_solve(delta)
	var drive := carried / delta
	var offset := value - place + carried
	var rate := velocity - drive
	var free := _offset_kept * offset + _offset_from_rate * rate
	var held := free.clamp(_low, _high if lowest >= _high.y else Vector2(_high.x, lowest))
	velocity = drive + _rate_from_offset * offset + _rate_kept * rate
	# at a limit it goes on at the speed of its place
	if held != free:
		velocity = Vector2(velocity.x if held.x == free.x else drive.x, velocity.y if held.y == free.y else drive.y)
	value = place + held
	return value


func _solve(delta: float) -> void:
	_delta = delta
	var across := RigSpring.motion_over(_hz.x, _damping.x, delta)
	var up := RigSpring.motion_over(_hz.y, _damping.y, delta)
	_offset_kept = Vector2(across.x, up.x)
	_offset_from_rate = Vector2(across.y, up.y)
	_rate_from_offset = Vector2(across.z, up.z)
	_rate_kept = Vector2(across.w, up.w)
