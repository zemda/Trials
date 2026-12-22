class_name Rocker
extends Node2D
## A cut-out that someone behind the stage pushes to and fro.

@export var way := Vector2(9.0, 2.0)
## in radians
@export var lean := 0.0
@export var period := 5.0
@export_range(0.0, 1.0) var phase := 0.0

var _home := Vector2.ZERO
var _clock := 0.0


func _ready() -> void:
	_home = position
	_clock = phase * period


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, period)
	var turn := _clock / period * TAU
	position = _home + Vector2(way.x * sin(turn), way.y * cos(turn))
	rotation = lean * sin(turn + 0.7)
