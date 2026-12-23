class_name Sweeper
extends Node2D

signal swept

## s for one stroke of the broom
@export var stroke := 1.15
## px/s and px to both sides of his lantern
@export var pace := 2.6
@export var reach := 44.0
## s he leans on it before he goes back
@export var rests := 2.4

const SWEEPS_AT := 2

var _time := 0.0
var _rest := 0.0

@onready var _figure: Sprite2D = $Figure


func _process(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_figure.flip_h = not _figure.flip_h
		return
	_time += delta
	var frame := int(_time / stroke * _figure.hframes) % _figure.hframes
	if frame != _figure.frame:
		_figure.frame = frame
		if frame == SWEEPS_AT:
			swept.emit()
	var way := -1.0 if _figure.flip_h else 1.0
	_figure.position.x += way * pace * delta
	if _figure.position.x * way > reach and frame == 0:
		_rest = rests
