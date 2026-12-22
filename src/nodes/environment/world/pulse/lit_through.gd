class_name LitThrough
extends Node2D
## What hangs below it lets the light behind the wall through, most of it on a beat.

const AGE := &"age"
const OVER := 4.0

@export var skin: ShaderMaterial

var _heart: Heartbeat


func _ready() -> void:
	_heart = Heartbeat.of(self)


func _process(_delta: float) -> void:
	var since_beat := _heart.age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	skin.set_shader_parameter(AGE, minf(since_beat, OVER))
