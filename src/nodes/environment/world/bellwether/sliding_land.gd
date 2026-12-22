class_name SlidingLand
extends Node

## px a second
@export var speed := 224.0

var gone := 0.0


func _init() -> void:
	# before what lies on it and the houses
	process_physics_priority = -12
	add_to_group(LevelManager.STANDS_STILL)


func _physics_process(delta: float) -> void:
	gone += speed * delta
