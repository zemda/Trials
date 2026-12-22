extends Node2D

## degrees it rocks while it lies still
const ROCKS := 0.3
## degrees it leans for a tile per second it gains in a second
const LEANS := 0.06
const MOST := 1.1
const STIFF := 26.0
const LOSS := 3.0

var _speed := 0.0
var _lean := 0.0
var _swing := 0.0
var _age := 0.0

@onready var _float: LakeFloat = get_parent()
@onready var _lake := Lake.around(_float)


func _ready() -> void:
	_age = _float.position.x


func _process(delta: float) -> void:
	var step := minf(delta, 0.03)
	var gain := (_float.speed - _speed) / step
	_speed = _float.speed
	_swing += (STIFF * (-gain * LEANS - _lean) - LOSS * _swing) * step
	_lean = clampf(_lean + _swing * step, -MOST, MOST)
	_age += delta
	rotation_degrees = _lean + ROCKS * sin(_age * 1.2)
	# the lake takes it along when it turns over
	scale.y = _lake.under if absf(_lake.under) > 0.02 else 0.02
