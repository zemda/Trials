extends CrusherState


func is_lethal() -> bool:
	return ticks <= Crusher.LETHAL_GRACE_TICKS


func _transition() -> int:
	if ticks >= int(round(crusher.rest_time * Engine.physics_ticks_per_second)):
		return states.RETURN
	return states.NONE
