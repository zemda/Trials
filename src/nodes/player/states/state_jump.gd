extends FSMState


func update(delta: float) -> void:
	host.apply_gravity(delta)
	host.handle_jump()
	_handle_wall_jump()
	var input_axis = Input.get_axis("move_left", "move_right")
	host.handle_air_acceleration(input_axis, delta)
	host.apply_air_resistance(input_axis, delta)
	host.update_animations(input_axis)
	host.handle_downward_cast()


func _handle_wall_jump() -> void:
	var in_grace: bool = host.wall_jump_timer.time_left > 0.0
	if not host.is_on_wall_only() and not in_grace:
		return
	
	var wall_normal = host.get_wall_normal()
	if in_grace:
		wall_normal = host.last_wall_normal
	
	var pressed := 0.0
	if Input.is_action_just_pressed("move_left"):
		pressed = -1.0
	elif Input.is_action_just_pressed("move_right"):
		pressed = 1.0
	if pressed == 0.0 or (in_grace and pressed != signf(wall_normal.x)):
		return
	
	host.end_wall_jump_grace()
	host.velocity.x = wall_normal.x * host.movement_data.speed / 1.7 # tweak this rng nums for better wall-jumps
	if Input.is_action_pressed("move_up"):
		host.velocity.y = host.movement_data.jump_velocity * 0.7
		host.jumped.emit()
		if not host.jump_sound.is_playing():
			host.jump_sound.play()
	elif Input.is_action_pressed("move_down"):
		host.velocity.y = host.movement_data.jump_velocity * 0.35


func _transition() -> int:
	if host.wants_to_grab_rope():
		return states.SWINGING
	var ability: int = host.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if host.is_on_floor():
		if not host.velocity.is_zero_approx():
			return states.RUN
		else:
			return states.IDLE
	elif host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	elif host.abilities.wants_glide():
		return states.GLIDE
	else:
		return states.NONE
