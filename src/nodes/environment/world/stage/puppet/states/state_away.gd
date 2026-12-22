extends FSMState


func _enter() -> void:
	host.figure.visible = false
	host.is_held = true
	host.carries_nobody()


func _transition() -> int:
	return states.COMES if host.knows_a_take() and host.tick >= host.comes_at() and host.tick < host.begins() else states.NONE
