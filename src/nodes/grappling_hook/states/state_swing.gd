extends FSMState


func update(delta: float) -> void:
	if host.hooked:
		host.swing(delta)


func _transition() -> int:
	if not Input.is_action_pressed("grapple") or not host.hooked:
		return states.IDLE
	return states.NONE
