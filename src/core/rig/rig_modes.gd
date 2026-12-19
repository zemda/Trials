extends FSM
## The rig's modes, ticked by the rig right after it read the body, so a mode never poses from last tick's input.


func _physics_process(_delta: float) -> void:
	pass


func tick(delta: float) -> void:
	if current_state == null:
		return
	if not current_state.is_busy():
		current_state.handle_transition()
	if current_state.state_active:
		current_state.update(delta)
