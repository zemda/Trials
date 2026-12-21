extends PlayerState

var _wall_jumped := false


func _enter() -> void:
	_wall_jumped = false
	player.animated_sprite_2d.play("glide")


func update(delta: float) -> void:
	_wall_jumped = player.jump.from_wall()
	if _wall_jumped:
		return
	var data: PlayerMovementData = player.movement_data
	if player.velocity.y > data.glide_fall_speed:
		player.velocity.y = move_toward(player.velocity.y, data.glide_fall_speed, data.glide_brake * delta)
	else:
		var fall: float = player.velocity.y + player.get_gravity().y * data.gravity_scale * data.glide_gravity_scale * delta
		player.velocity.y = clampf(fall, -data.glide_rise_speed, data.glide_fall_speed)
	var axis := input_axis()
	if axis != 0.0:
		player.velocity.x = move_toward(player.velocity.x, data.glide_speed * axis, data.glide_acceleration * delta)
		player.update_sprite_flip(axis)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, data.glide_resistance * delta)
	player.props.push()


func _transition() -> int:
	if _wall_jumped:
		return states.JUMP
	if player.wants_to_grab_rope():
		return states.SWINGING
	if player.is_hooked():
		return states.GRAPPLING
	var ability: int = player.abilities.pressed_state(states)
	if ability != states.NONE:
		return ability
	if player.is_on_floor():
		if player.abilities.land_from_glide():
			return states.JUMP
		return landed_state()
	if not Input.is_action_pressed("move_up"):
		return states.JUMP
	return states.NONE
