class_name WeaverFray
extends Node2D
## The thread all of her hangs in gives way: fibres stand off it, more with every one that snaps.

@export var colour := Color(0.91, 0.86, 0.74)
@export var first := 16
@export var most := 46
## shares of the thread it frays at, and how far around
@export var places := Vector2(0.24, 0.76)
@export var around := 0.09

var _line: ThreadLine
var _count := 0
var _time := 0.0
## where, how long and how far they lean
var _fibres := PackedVector3Array()

@onready var _cue: SoundCue = $Cue


func _ready() -> void:
	for i in most:
		var at := places[i % 2] + (fposmod(i * 0.618, 1.0) * 2.0 - 1.0) * around
		_fibres.append(Vector3(at, 5.0 + fposmod(i * 2.7, 7.0), fposmod(i * 1.7, 5.0) - 2.5))
	take_off()


func put_on(line: ThreadLine) -> void:
	_line = line
	_count = first
	visible = true
	set_physics_process(true)


func take_off() -> void:
	_line = null
	visible = false
	set_physics_process(false)


func snap() -> void:
	_count = mini(_count + 3, most)
	_cue.say_at(_line.point_at(_fibres[_count - 1].x), &"fray")


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, TAU)
	queue_redraw()


func _draw() -> void:
	if _line == null:
		return
	for i in _count:
		var fibre := _fibres[i]
		var foot := to_local(_line.point_at(fibre.x))
		draw_line(foot, foot + Vector2(fibre.z + sin(_time * 3.0 + i), fibre.y * (-1.0 if i % 3 else 0.7)), colour, 1.0)
