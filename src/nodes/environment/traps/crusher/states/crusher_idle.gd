extends CrusherState


func _transition() -> int:
	if crusher.wants_to_slam():
		return states.WARN
	return states.NONE
