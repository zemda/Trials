extends CPUParticles2D


func burst_at(at: Vector2) -> void:
	global_position = at
	reset_physics_interpolation()
	restart()
