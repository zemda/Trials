extends FSMState


func _enter() -> void:
	host.animated_sprite_2d.play("glide")


func update(delta: float) -> void:
	var data: PlayerMovementData = host.movement_data
	if host.velocity.y > data.glide_fall_speed:
		host.velocity.y = move_toward(host.velocity.y, data.glide_fall_speed, data.glide_brake * delta)
	else:
		var fall: float = host.velocity.y + host.get_gravity().y * data.gravity_scale * data.glide_gravity_scale * delta
		host.velocity.y = clampf(fall, -data.glide_rise_speed, data.glide_fall_speed)
	var input_axis := Input.get_axis("move_left", "move_right")
	if input_axis != 0.0:
		host.velocity.x = move_toward(host.velocity.x, data.glide_speed * input_axis, data.glide_acceleration * delta)
		host.update_sprite_flip(input_axis)
	else:
		host.velocity.x = move_toward(host.velocity.x, 0.0, data.glide_resistance * delta)
	host.handle_downward_cast()


func _transition() -> int:
	if host.wants_to_grab_rope():
		return states.SWINGING
	if host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	var ability: int = host.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if host.is_on_floor():
		if host.abilities.land_from_glide():
			return states.JUMP
		return states.RUN if Input.get_axis("move_left", "move_right") != 0.0 else states.IDLE
	if not Input.is_action_pressed("move_up"):
		return states.JUMP
	return states.NONE
