extends FSMState


func _enter() -> void:
	host.show_sample(true)
	host.can_carry()


func update(_delta: float) -> void:
	host.show_sample()


func _transition() -> int:
	if host.has_lost_floor():
		return states.HANGS
	return states.STAYS if host.sample() >= host.part.samples - 1 else states.NONE
