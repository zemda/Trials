class_name WindingWheels
extends Node2D
## Wheels on one belt. They wind the threads of the room, and they turn its house over.

## times a belt goes past while the first wheel goes round once
const BELTS_ROUND := 5.0
## seconds without the turn that was to come
const IN_VAIN := 1.0

@export var wheels: Array[Node2D] = []
## turns of each for one of the first
@export var gears: PackedFloat32Array = []
@export var belts: Array[Sprite2D] = []
## px of thread that go round the first one, over TAU
@export var radius := 100.0
## radians a second while the house turns over
@export var thrown := 5.0
@export var starts_in := 0.6
@export var runs_out_in := 3.0

var _starts := INF
var _runs_out := INF
var _pull := 0.0
var _winds := 0.0
var _angle := 0.0
var _clock := 0.0
var _threads: Array[HeelThread] = []
var _lengths: PackedFloat32Array = []


func _ready() -> void:
	for ahead: TurnAhead in RoomThings.find(self, "TurnAhead"):
		ahead.comes.connect(func() -> void: _starts = 0.0)
		ahead.house.turned.connect(_on_turned)
	_threads.assign(RoomThings.find(self, "HeelThread"))
	_lengths.resize(_threads.size())


func _physics_process(delta: float) -> void:
	var grown := 0.0
	for i in _threads.size():
		var now := _threads[i].length()
		grown += maxf(now - _lengths[i], 0.0)
		_lengths[i] = now
	_pull = grown / delta / radius


func _process(delta: float) -> void:
	_clock += delta
	_starts += delta
	_runs_out += delta
	_winds = lerpf(_winds, _pull, 1.0 - exp(-14.0 * delta))
	# mirrored it still goes round the way it did
	var way := signf(global_transform.determinant())
	_angle = fposmod(_angle + (_throw() + _winds) * way * delta, TAU)
	for i in wheels.size():
		wheels[i].rotation = (_angle + 0.02 * sin(_clock * 0.37)) * gears[i]
	for belt in belts:
		var way_along := signf(belt.scale.x * belt.scale.y)
		var length := belt.region_rect.size.x
		belt.region_rect.position.x = -fposmod(way_along * _angle / TAU * BELTS_ROUND, 1.0) * length


func _throw() -> float:
	if _runs_out < runs_out_in:
		return thrown * pow(1.0 - _runs_out / runs_out_in, 2.0)
	return thrown * pow(minf(_starts / starts_in, 1.0), 2.0) if _starts < IN_VAIN else 0.0


func _on_turned() -> void:
	_starts = INF
	_runs_out = 0.0
