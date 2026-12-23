extends TrapState

@onready var shears: Shears = owner


func pose() -> void:
	shears.pose_blades(1.0, 1.0)
	shears.lit = move_toward(shears.lit, 0.0, shears.get_physics_process_delta_time() / Shears.DIM)
	if shears.lit == 0.0:
		shears.set_physics_process(false)
