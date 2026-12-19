extends FSMState


func update(delta: float) -> void:
	host.apply_gravity(delta)
	var input_axis = Input.get_axis("move_left", "move_right")
	host.handle_acceleration(input_axis, delta)
	host.apply_friction(input_axis, delta)
	host.update_animations(input_axis)
	host.handle_downward_cast()


func _transition() -> int:
	if host.wants_to_grab_rope():
		return states.SWINGING
	var ability: int = host.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	var input_axis = Input.get_axis("move_left", "move_right")
	if input_axis == 0:
		return states.IDLE
	elif host.wants_to_jump():
		return states.JUMP
	elif host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	elif host.abilities.wants_glide():
		return states.GLIDE
	else:
		return states.NONE
