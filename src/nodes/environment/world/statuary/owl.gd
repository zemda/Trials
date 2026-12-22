class_name Owl
extends Node2D
## sits on what is stone for good, its head turns away from open eyes and watches him when none are on it

## s to turn the head round
const TURN := 0.16

var _stared := -2
var _from := 0.0

@onready var _gaze := PlayerGaze.of(self)
@onready var _head: Sprite2D = $Head


## other eyes than his, every tick while they are open
func stare(eyes: Vector2) -> void:
	_stared = Engine.get_physics_frames()
	_from = eyes.x


func _process(delta: float) -> void:
	var open := Engine.get_physics_frames() - _stared <= 1
	var eyes := _from if open else _gaze.eyes().x
	var away := signf(global_position.x - eyes)
	var to := away if open or _gaze.sees(global_position) else -away
	if to != 0.0 and _head.scale.x != to:
		_head.scale.x = move_toward(_head.scale.x, to, delta * 2.0 / TURN)
