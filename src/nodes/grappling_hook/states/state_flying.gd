extends FSMState


func update(_delta: float) -> void:
	if not host.can_grapple() or not (Input.is_action_pressed("grapple") or host.hooked):
		host.cleanup_current_hook()


func _transition() -> int:
	if host.hooked:
		return states.PULL if host.is_pulling() else states.SWING
	if host.get_anchor() == null:
		return states.IDLE
	return states.NONE
