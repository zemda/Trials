extends TrialsTest


func test_flying_passes_through_a_wall_and_unranks_the_run() -> void:
	await load_level(LevelCatalog.first())
	var start := player().global_position
	await tap_z()
	await physics_frames(2)
	check(player().collision_mask == 0, "the player still collides while flying")
	check(GameManager.session.unranked_reason() == FlyMode.REASON, "the run is %s" % GameManager.session)

	press("move_left")
	await physics_frames(120)
	release("move_left")
	check(player().global_position.x < start.x - 300.0, "flying only got to %s from %s" % [player().global_position, start])
	check(is_zero_approx(player().velocity.length()), "flying built up velocity %s" % player().velocity)

	await tap_z()
	await physics_frames(2)
	check(player().collision_mask != 0, "the collision did not come back")


func tap_z() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Z
	key.pressed = true
	Input.parse_input_event(key)
	await between_ticks()
