class_name NightLamp
extends Node2D

const LIT := &"by_night_lamp"

## s from one flicker to the next
@export var flickers := Vector2(3.5, 9.0)
@export var flicker_time := 0.5
## of its light that a flicker takes
@export var sinks := 0.4

var _wait := 2.6
var _left := 0.0
var _level := 1.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(flickers.x, flickers.y)
		_left = flicker_time
	_left = maxf(_left - delta, 0.0)
	var part := _left / flicker_time
	var level := 1.0 - sinks * part * absf(sin(part * 9.0))
	if level == _level:
		return
	_level = level
	get_tree().set_group(LIT, &"modulate", Color(level, level, level))
	UnderBoards.tell(get_tree(), "alone_power", level)
