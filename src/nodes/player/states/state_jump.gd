extends PlayerState


func update(delta: float) -> void:
	apply_gravity(delta)
	player.jump.from_ground()
	player.jump.from_wall()
	var axis := input_axis()
	steer_in_air(axis, delta)
	apply_air_resistance(axis, delta)
	player.update_animations(axis)
	player.props.push()


func _transition() -> int:
	if player.wants_to_grab_rope():
		return states.SWINGING
	var ability: int = player.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if player.is_on_floor():
		return states.IDLE if player.velocity.is_zero_approx() else states.RUN
	if player.is_hooked():
		return states.GRAPPLING
	if player.abilities.wants_glide():
		return states.GLIDE
	return states.NONE
