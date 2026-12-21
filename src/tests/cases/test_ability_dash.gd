extends AbilityTest


func _dash() -> Vector2:
	var start := player().global_position
	await tap(AbilityInputs.DASH)
	var ticks := await ticks_until(func() -> bool: return state() != &"DASH", 60)
	check(ticks > 0, "the dash ends")
	return player().global_position - start


func test_dash_covers_its_distance_and_ignores_gravity() -> void:
	await arena(DASH)
	var data := player().movement_data
	var moved := await _dash()
	check_near(moved.x, data.dash_distance, 1.0, "a ground dash covers dash_distance")

	await place(ORIGIN)
	await jump_to_apex()
	moved = await _dash()
	check_near(moved.y, 0.0, 1.0, "no gravity while dashing in the air")
	check_near(moved.x, data.dash_distance, 1.0, "an air dash covers dash_distance")
	check_near(player().velocity.x, data.dash_distance / data.dash_duration * data.dash_end_momentum, 1.0,
			"some momentum is kept after the dash")
	await clear()


func test_one_charge_until_the_ground_refills_it() -> void:
	await arena(DASH)
	await jump_to_apex()
	await _dash()
	check(not player().abilities.is_dash_charged(), "the dash is spent")
	await tap(AbilityInputs.DASH)
	await get_tree().physics_frame
	check(state() != &"DASH", "a second dash in the same jump does nothing")
	var landed := await ticks_until(func() -> bool: return player().is_on_floor(), 120)
	check(landed > 0, "the player lands")
	var refilled := await ticks_until(func() -> bool: return player().abilities.is_dash_charged(), 60)
	check(refilled >= 0, "the ground refills the dash")
	await tap(AbilityInputs.DASH)
	await get_tree().physics_frame
	check(state() == &"DASH", "the refilled dash works")
	await clear()
