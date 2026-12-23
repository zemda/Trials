class_name Owl
extends Node2D
## sits on what is stone for good, its head turns away from open eyes and watches him when none are on it

## open eyes came to rest on it
signal stared_at

## s to turn the head round
const TURN := 0.16

## turns away as soon as its lids tremble
@export var fears: Mask

var _stared := -2
var _from := 0.0

@onready var _gaze := PlayerGaze.of(self)
@onready var _head: Sprite2D = $Head


## other eyes than his, every tick while they are open
func stare(eyes: Vector2) -> void:
	var tick := Engine.get_physics_frames()
	if tick - _stared > Engine.physics_ticks_per_second / 4.0:
		stared_at.emit()
	_stared = tick
	_from = eyes.x


func _process(delta: float) -> void:
	if fears != null and fears.is_awake():
		stare(fears.look.eyes())
	var open := Engine.get_physics_frames() - _stared <= 1
	var eyes := _from if open else _gaze.eyes().x
	var away := signf(global_position.x - eyes)
	var to := away if open or _gaze.sees(global_position) else -away
	if to != 0.0 and _head.scale.x != to:
		_head.scale.x = move_toward(_head.scale.x, to, delta * 2.0 / TURN)
