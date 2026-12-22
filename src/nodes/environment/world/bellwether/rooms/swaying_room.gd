class_name SwayingRoom
extends Node2D
## a room in a house at full gallop: what is loose slides, what is held swings

@export var slides: Array[Node2D] = []
@export var slide := 7.0
@export var swings: Array[Node2D] = []
@export var swing := 0.22
## strides in a second
@export var pace := 0.45
## the light that falls in between the thorns
@export var moon: CanvasItem

var _rests := PackedFloat32Array()
var _time := 0.0


func _ready() -> void:
	for thing in slides:
		_rests.append(thing.position.x)


func _process(delta: float) -> void:
	_time += delta * pace * TAU
	for i in slides.size():
		slides[i].position.x = _rests[i] + slide * clampf(1.6 * sin(_time), -1.0, 1.0)
	for i in swings.size():
		swings[i].rotation = swing * sin(_time * (2.0 + i))
	if moon != null:
		moon.modulate.a = 0.75 + 0.25 * sin(_time * 7.0) * sin(_time * 3.1)
