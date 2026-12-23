extends Node2D

## degrees it rocks while it lies still
const ROCKS := 0.3
## degrees it leans for a tile per second it gains in a second
const LEANS := 0.06
const MOST := 1.1
const STIFF := 26.0
const LOSS := 3.0
## px and s of the small jerk to where the next beat drives it
const TUG := 3.0
const TUG_TIME := 0.45
const TUG_TILT := 3.5

var _speed := 0.0
var _lean := 0.0
var _swing := 0.0
var _age := 0.0
var _tug := 0.0
var _tug_age := TUG_TIME

@onready var _float: LakeFloat = get_parent()
@onready var _lake := Lake.around(_float)


func _ready() -> void:
	_age = _float.position.x
	_lake.tugged.connect(_on_tugged)


func _process(delta: float) -> void:
	var step := minf(delta, 0.03)
	var gain := (_float.speed - _speed) / step
	_speed = _float.speed
	_swing += (STIFF * (-gain * LEANS - _lean) - LOSS * _swing) * step
	_lean = clampf(_lean + _swing * step, -MOST, MOST)
	_age += delta
	rotation_degrees = _lean + ROCKS * sin(_age * 1.2)
	_tug_age = minf(_tug_age + delta, TUG_TIME)
	position.x = _tug * TUG * sin(PI * sqrt(_tug_age / TUG_TIME))
	# the lake takes it along when it turns over
	scale.y = _lake.under if absf(_lake.under) > 0.02 else 0.02


func _on_tugged(way: float) -> void:
	_tug = way
	_tug_age = 0.0
	_swing -= way * TUG_TILT
