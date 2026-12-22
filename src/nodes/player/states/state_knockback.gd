extends PlayerState


func _enter() -> void:
	player.animated_sprite_2d.play("jump")


func update(delta: float) -> void:
	if player.is_dead:
		transition_to_default.emit()
		return
	if player._knockback_velocity != Vector2.ZERO:
		if player.velocity.y > 0:
			player.velocity.y = 0
		player.velocity += player._knockback_velocity
		player.velocity = player.velocity.clamp(Vector2(-300, -400), Vector2(300, 300))

	apply_gravity(delta)
	player.jump.from_ground()

	var data := player.movement_data
	var axis := input_axis()
	if axis != 0.0:
		player.velocity.x += axis * data.air_acceleration * delta * 0.5
	if player.is_on_wall_only() and Input.is_action_just_pressed("move_up"):
		var normal := player.get_wall_normal()
		player.velocity.x += normal.x * data.speed
		if player.jump.spend_wall(normal):
			player.velocity.y += data.jump_velocity

	apply_air_resistance(axis, delta)
	player.update_animations(axis)
	player.props.push()


func _transition() -> int:
	if player.wants_to_grab_rope():
		return states.SWINGING
	if player.is_hooked():
		return states.GRAPPLING
	if player.is_in_knockback():
		return states.NONE
	if player.is_on_floor():
		return landed_state()
	return states.JUMP
