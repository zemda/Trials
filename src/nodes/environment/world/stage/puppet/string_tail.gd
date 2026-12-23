class_name StringTail
extends RefCounted
## What hangs out of the lower fist, short and soft.

const STICKS := 7
const GRAVITY := Vector2(0.0, 700.0)
## px a fist moves on it in a tick when the other one is the lower one from there on
const CHANGES := 2.5
## px/s it gets longer with, and gets when a hand lets go of it
const RUNS := 260.0
const FLICK := 34.0

var points: PackedVector2Array:
	get:
		return _body.points

var _body := VerletBody.new()
var _stick := 0.0
var _flick := FLICK
var _were := PackedVector2Array()
var _were_before := PackedVector2Array()


func _init() -> void:
	for i in STICKS + 1:
		_body.add_point(Vector2.DOWN * i)
		if i > 0:
			_body.link(i - 1, i)
	_body.pinned[0] = 1
	_body.keep = 0.95
	_were.resize(STICKS + 1)
	_were_before.resize(STICKS + 1)


## tight from the fist to where it was tied
func start(fist: Vector2, tied: Vector2) -> void:
	_stick = maxf(fist.distance_to(tied) / STICKS, 0.1)
	for i in STICKS + 1:
		_body.points[i] = fist.lerp(tied, float(i) / STICKS)
		_body.previous[i] = _body.points[i]


func step(fist: Vector2, length: float, delta: float) -> void:
	if fist.distance_squared_to(_body.points[0]) > CHANGES * CHANGES:
		_run_through(fist, delta)
	_body.points[0] = fist
	_body.previous[0] = fist
	_stick = move_toward(_stick, length / STICKS, RUNS * delta / STICKS)
	_body.set_stick_length(_stick)
	_body.step(GRAVITY, delta)


## the same curve from the other fist on
func _run_through(fist: Vector2, delta: float) -> void:
	for i in STICKS + 1:
		_were[i] = _body.points[i]
		_were_before[i] = _body.previous[i]
	var fed := fist.distance_to(_were[0]) * signf(_were[0].y - fist.y)
	var stick := maxf(_stick + fed / STICKS, 0.1)
	for i in range(1, STICKS + 1):
		var along := (i * stick - fed) / _stick
		var link := clampi(floori(along), 0, STICKS - 1)
		var part := along - link
		_body.points[i] = fist.lerp(_were[0], i * stick / fed) if along < 0.0 else _were[link].lerp(_were[link + 1], part)
		_body.previous[i] = _body.points[i] if along < 0.0 else _were_before[link].lerp(_were_before[link + 1], part)
	_stick = stick
	_flick = -_flick
	_body.push(STICKS / 2, Vector2(_flick, 0.0), delta)
