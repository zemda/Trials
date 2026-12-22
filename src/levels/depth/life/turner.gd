class_name Turner
extends Node2D
## Turns with the wind, a gust speeds it up.

## radians per second when the wind is calm
@export var speed := 0.22
@export var gust := 0.16


func _physics_process(delta: float) -> void:
	rotation = fposmod(rotation + (speed + gust * Breeze.at(global_position.x)) * delta, TAU)
