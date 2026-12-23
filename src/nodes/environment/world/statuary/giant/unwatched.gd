class_name Unwatched
extends SeenStone
## What hangs or was thrown goes on only behind his back, and stops as it is when he looks.

## s until it moves as fast as it can
const WAKE := 0.6

## swing round their pivot
@export var swings: Array[Sprite2D] = []
## cloth, held by its upper edge
@export var blows: Array[Sprite2D] = []
## go round and round
@export var turns: Array[Sprite2D] = []
## radians to each side
@export var swing := 0.16
@export var blow := 0.14
## s there and back, or once round
@export_range(0.2, 20.0) var period := 3.0

var _moving: Array[Sprite2D] = []
var _rest := PackedFloat32Array()
var _clock := PackedFloat32Array()
var _pace := PackedFloat32Array()


func _ready() -> void:
	super()
	_moving = swings + blows + turns
	_rest.resize(_moving.size())
	_clock.resize(_moving.size())
	_pace.resize(_moving.size())
	for i in _moving.size():
		_rest[i] = _moving[i].skew if _blows(i) else _moving[i].rotation
		_clock[i] = fmod(i * 0.618, 1.0)
		_pose(i)


func _process(delta: float) -> void:
	super(delta)
	for i in _moving.size():
		if _gaze.sees(_moving[i].global_position):
			_pace[i] = 0.0
			continue
		_pace[i] = minf(_pace[i] + delta / WAKE, 1.0)
		_clock[i] = fmod(_clock[i] + delta * _pace[i] / period, 1.0)
		_pose(i)


func _pose(i: int) -> void:
	var turn := _clock[i] * TAU
	if i < swings.size():
		_moving[i].rotation = _rest[i] + swing * sin(turn)
	elif _blows(i):
		_moving[i].skew = _rest[i] + blow * (0.7 * sin(turn) + 0.3 * sin(2.0 * turn + i))
	else:
		_moving[i].rotation = _rest[i] + turn


func _blows(i: int) -> bool:
	return i >= swings.size() and i < swings.size() + blows.size()
