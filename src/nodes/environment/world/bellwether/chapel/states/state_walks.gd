extends ChapelState


func update(delta: float) -> void:
	chapel.gait.walk(delta)


func rung() -> void:
	transition_to.emit(states.BRACED)
