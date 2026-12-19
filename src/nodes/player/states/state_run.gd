extends PlayerState


func update(delta: float) -> void:
	apply_gravity(delta)
	var axis := input_axis()
	run(axis, delta)
	apply_friction(axis, delta)
	player.update_animations(axis)
	player.props.push()


func _transition() -> int:
	if player.wants_to_grab_rope():
		return states.SWINGING
	var ability: int = player.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if input_axis() == 0.0:
		return states.IDLE
	if player.jump.wants():
		return states.JUMP
	if player.is_hooked():
		return states.GRAPPLING
	if player.abilities.wants_glide():
		return states.GLIDE
	return states.NONE
