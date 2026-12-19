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


func test_held_direction_aims_in_eight_ways() -> void:
	await arena(DASH)
	await jump_to_apex()
	press("move_left")
	press("move_up")
	var moved := await _dash()
	metric("diagonal_dash", moved)
	check(moved.x < -50.0 and moved.y < -50.0, "up-left dashes up and left (%s)" % moved)
	check_near(moved.length(), player().movement_data.dash_distance, 1.5, "a diagonal dash is as long as a straight one")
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


func test_a_press_just_before_the_refill_is_kept() -> void:
	await arena(DASH)
	var data := player().movement_data
	var block := roundi((data.dash_duration + data.dash_cooldown) * Engine.physics_ticks_per_second)
	var buffer := roundi(data.dash_buffer * Engine.physics_ticks_per_second)
	await tap(AbilityInputs.DASH)
	await physics_frames(block - buffer - 4)
	await tap(AbilityInputs.DASH)
	await physics_frames(buffer + 6)
	check(state() != &"DASH", "a press long before the refill is dropped")

	await place(ORIGIN)
	await tap(AbilityInputs.DASH)
	await physics_frames(block - 3)
	await tap(AbilityInputs.DASH)
	var dashed := await ticks_until(func() -> bool: return state() == &"DASH", buffer + 3)
	check(dashed > 0, "a press a few ticks before the refill dashes once it is back")
	await clear()


func test_a_hook_shot_cuts_the_dash_short() -> void:
	await arena(DASH)
	var start := player().global_position
	await tap(AbilityInputs.DASH)
	await physics_frames(2)
	await tap(&"grapple")
	await get_tree().physics_frame
	check(state() != &"DASH", "shooting the hook ends the dash (state %s)" % state())
	check(player().global_position.x - start.x < player().movement_data.dash_distance * 0.6, "the cut dash is short")
	await clear()


func test_nothing_happens_without_the_ability() -> void:
	await arena(0)
	var start := player().global_position
	await tap(AbilityInputs.DASH)
	await physics_frames(12)
	check(state() == &"IDLE", "the dash key does nothing (state %s)" % state())
	check_near(player().global_position.x, start.x, 0.01, "the player did not move")
	check(not player().get_node("AbilityHud").visible, "the ability HUD stays hidden")
	await clear()
