extends TrapState

@onready var shears: Shears = owner


func _enter() -> void:
	pose()
	for blade: Node2D in [shears.get_node("Upper"), shears.get_node("Lower")]:
		blade.reset_physics_interpolation()
	shears.show()


func pose() -> void:
	var seconds := ticks / float(Engine.physics_ticks_per_second)
	shears.pose_blades(minf(seconds / shears.close_time, 1.0), minf(seconds / Shears.SLIDE, 1.0))


func is_lethal() -> bool:
	return ticks / float(Engine.physics_ticks_per_second) >= Shears.SLIDE


func _transition() -> int:
	return states.SHUT if ticks >= roundi(shears.close_time * Engine.physics_ticks_per_second) else states.NONE
