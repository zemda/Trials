class_name TrapFSM
extends FSM


func _ready() -> void:
	super()
	set_physics_process(false)


func tick(delta: float) -> void:
	var state := current_state as TrapState
	if state == null:
		return
	state.ticks += 1
	if state.state_active:
		state.update(delta)
	if not state.is_busy():
		state.handle_transition()
