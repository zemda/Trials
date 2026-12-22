class_name Crash
extends Node2D


func burst(at: Vector2) -> void:
	global_position = at
	reset_physics_interpolation()
	for cloud: CPUParticles2D in get_children():
		cloud.restart()
