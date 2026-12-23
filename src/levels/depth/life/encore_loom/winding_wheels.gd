class_name WindingWheels
extends Node2D
## Wheels on one belt. When the house turns over they are thrown round with it and run out.

@export var wheels: Array[Node2D] = []
## turns of each for one of the first
@export var gears: PackedFloat32Array = []
@export var runs_for := 4.0
## turns of the first one
@export var turns := 0.5

var _left := 0.0
var _angle := 0.0
var _clock := 0.0


func _ready() -> void:
	for house: TurnedSet in RoomThings.find(self, "TurnedSet"):
		house.turned.connect(func() -> void: _left = runs_for)


func _process(delta: float) -> void:
	_clock += delta
	var before := _run()
	_left = maxf(_left - delta, 0.0)
	_angle = fmod(_angle + _run() - before, TAU)
	for i in wheels.size():
		wheels[i].rotation = (_angle + 0.02 * sin(_clock * 0.37)) * gears[i]


func _run() -> float:
	return -turns * TAU * pow(_left / runs_for, 3.0)
