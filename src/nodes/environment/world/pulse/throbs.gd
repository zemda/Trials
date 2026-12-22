class_name Throbs
extends Node
## What it hangs on draws together on every beat and swells back.

const DRAWN := 0.12
const BACK := 0.7

@export var by := 0.09

@onready var _thing: Node2D = get_parent()
@onready var _size := _thing.scale
@onready var _heart := Heartbeat.of(self)


func _process(_delta: float) -> void:
	var age := minf(_heart.age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second, BACK)
	var drawn := smoothstep(0.0, DRAWN, age) * (1.0 - smoothstep(DRAWN, BACK, age))
	_thing.scale = _size * (1.0 - by * drawn)
