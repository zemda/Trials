extends TrapState

@onready var shears: Shears = owner


func _enter() -> void:
	shears.pose_blades(0.0, 1.0)
	shears.hide()
	shears.set_physics_process(false)
