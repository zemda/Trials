extends AbilityTest


func test_holding_jump_caps_the_fall() -> void:
	await arena(GLIDE)
	var data := player().movement_data
	await place(ORIGIN + Vector2(0.0, -600.0), 20)
	check(player().velocity.y > data.glide_fall_speed * 2.0, "the player falls fast before gliding")
	await between_ticks()
	press("move_up")
	await physics_frames(30)
	check(state() == &"GLIDE", "holding jump in the air glides (state %s)" % state())
	check_near(player().velocity.y, data.glide_fall_speed, 0.5, "a glide sinks at glide_fall_speed")
	release("move_up")
	await physics_frames(20)
	check(state() == &"JUMP", "letting go ends the glide (state %s)" % state())
	check(player().velocity.y > data.glide_fall_speed * 2.0, "letting go falls at the normal speed again")
	await clear()
