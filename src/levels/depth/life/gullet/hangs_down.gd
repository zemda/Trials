class_name HangsDown
extends Node2D
## Hangs from its origin on a plane. When he turns the hall over it swings to the side that is down now.

const FALL := 2.1
const SWING := 4.9
const OVER := 4.0

@export var delay := 0.1
## quicker for a short one
@export var pace := 1.0
## which way it falls, 1 or -1
@export var way := 1.0
## how far it goes, less than half a turn for what the draught leans over
@export var over := PI
@export var sway := 0.03
@export var period := 5.0

var _age := OVER
var _from := 0.0
var _to := 0.0
var _at := 0.0
var _clock := 0.0

@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	_clock = fposmod(position.x * 0.37, period)
	if _halls != null:
		_halls.turned.connect(_on_turned)


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, period)
	if _age < OVER:
		_age += delta * pace
	elif _halls != null and _halls.mirror.over != (_to != 0.0):
		_to = over * way if _to == 0.0 else 0.0
	var late := maxf(_age, 0.0)
	var left := exp(-FALL * late) * (cos(SWING * late) + FALL / SWING * sin(SWING * late)) if _age < OVER else 0.0
	_at = lerpf(_to, _from, left) + sway * sin(_clock / period * TAU)
	_hang(_at)


func _hang(angle: float) -> void:
	rotation = angle


func _on_turned() -> void:
	if not can_process():
		return
	_from = _at
	_to = over * way if _to == 0.0 else 0.0
	_age = -delay * pace
