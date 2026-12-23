class_name WingLook
extends CostumeLook
## Two wings that beat slowly while he stands, fold up when he runs and tremble when they carry him.

const RUNS := 60.0
const FOLDS := 9.0

## Hz while he stands, while he flies up and while they carry him
@export var breath := 0.45
@export var flap := 4.0
@export var tremble := 12.0

var _time := 0.0
## 1 is wide open
var _spread := 0.8
## up from the shoulder
var _lift := 0.0

@onready var _wings: Array[Node2D] = [$Left, $Right]


func move(wearer: MotionInput, delta: float) -> void:
	_time += delta
	var spread := 0.86 + 0.14 * _wave(breath)
	var lift := 0.05 * _wave(breath)
	if wearer != null and wearer.ability == &"glide":
		spread = 1.0
		lift = 0.12
	elif wearer != null and not wearer.on_floor:
		spread = 0.84 + 0.16 * _wave(flap)
		lift = 0.3 * _wave(flap)
	elif wearer != null and absf(wearer.velocity.x) > RUNS:
		spread = 0.4
		lift = -0.5
	var follows := 1.0 - exp(-FOLDS * delta)
	_spread = lerpf(_spread, spread, follows)
	_lift = lerpf(_lift, lift, follows)
	var shakes := 0.045 * _wave(tremble) if spread == 1.0 else 0.0
	for i in 2:
		var side := i * 2.0 - 1.0
		_wings[i].scale.x = side * _spread
		_wings[i].rotation = -side * (_lift + shakes)


func _wave(per_second: float) -> float:
	return sin(_time * TAU * per_second)
