class_name ToothGate
extends Node2D
## tusks from both walls that shut a throat, they fly up against the walls when its ring opens

const STIFFNESS := 210.0
const DAMPING := 13.0
const STILL := 0.002
const TWITCH := 4.0
## how much the shorter one is behind
const LATER := 0.88

@export var ring: MuscleRing
## how far they swing up
@export_range(0.0, 90.0, 1.0, "suffix:°") var swings := 68.0

var _open := 0.0
var _speed := 0.0
var _goal := 0.0

@onready var _tusks: Array[Node] = $Left.get_children() + $Right.get_children()


func _ready() -> void:
	ring.turned.connect(_on_turned)
	set_process(false)


func _process(delta: float) -> void:
	_speed += ((_goal - _open) * STIFFNESS - _speed * DAMPING) * delta
	_open += _speed * delta
	if absf(_goal - _open) + absf(_speed) < STILL:
		_open = _goal
		_speed = 0.0
		set_process(false)
	for index in _tusks.size():
		var tusk := _tusks[index] as Node2D
		tusk.rotation = -deg_to_rad(swings) * _open * (LATER if index % 2 == 1 else 1.0)


## moves and stays as it was
func twitch() -> void:
	_speed += TWITCH
	set_process(true)


func _on_turned(solid: bool) -> void:
	_goal = 0.0 if solid else 1.0
	set_process(true)
