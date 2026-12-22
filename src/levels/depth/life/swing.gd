class_name Swing
extends Node2D

## widest lean, in radians
@export var reach := 0.16
## seconds there and back
@export var period := 9.0

var _clock := 0.0


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, period)
	rotation = reach * sin(_clock / period * TAU)
