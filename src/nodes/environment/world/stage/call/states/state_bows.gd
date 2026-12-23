extends FSMState


func _enter() -> void:
	host.guests.welcome(GameManager.session.tries.falls_in)


func update(delta: float) -> void:
	host.guests.act_on(delta)


func _transition() -> int:
	return states.OVER if host.guests.is_done() or Input.is_action_just_pressed(AgainInput.ACTION) else states.NONE


func _exit() -> void:
	host.guests.send_away()
