extends AbilityTest

const UPDRAFT_FLOOR := Vector2(1328.0, 0.0)
const LEDGE_LEFT := 1408.0
const LEDGE_TOP := -128.0


func _glide_from_the_ground() -> void:
	await between_ticks()
	press("move_up")
	var glided := await ticks_until(func() -> bool: return state() == &"GLIDE", 90)
	check(glided > 0, "a held jump turns into a glide after the apex")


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


func test_a_held_glide_lands_without_a_hop() -> void:
	await arena(GLIDE)
	await _glide_from_the_ground()
	var landed := await ticks_until(func() -> bool: return player().is_on_floor(), 600)
	check(landed > 0, "the glide lands")
	await physics_frames(20)
	check(player().is_on_floor(), "holding jump through the landing does not jump again")
	release("move_up")
	await get_tree().physics_frame
	await between_ticks()
	press("move_up")
	var jumped := await ticks_until(func() -> bool: return player().velocity.y < 0.0, 5)
	check(jumped > 0, "a fresh press after the landing jumps")
	await clear()


func test_a_press_just_before_landing_jumps() -> void:
	await arena(GLIDE)
	var floor_y := player().global_position.y
	await _glide_from_the_ground()
	await ticks_until(func() -> bool: return player().global_position.y > floor_y - 6.0, 600)
	release("move_up")
	await get_tree().physics_frame
	await between_ticks()
	press("move_up")
	var jumped := await ticks_until(func() -> bool: return player().velocity.y < -200.0, 12)
	check(jumped > 0, "a press a few pixels above the floor jumps on touchdown")
	await clear()


func test_coyote_time_still_gives_a_full_jump() -> void:
	await arena(GLIDE)
	var top := ORIGIN + Vector2(0.0, -300.0)
	solid(top + Vector2(0.0, 16.0), Vector2(120.0, 32.0))
	await place(top)
	press("move_right")
	await ticks_until(func() -> bool: return not player().is_on_floor(), 120)
	await physics_frames(2)
	press("move_up")
	var fastest_up := 0.0
	for tick in 6:
		await get_tree().physics_frame
		fastest_up = maxf(fastest_up, -player().velocity.y)
	check(fastest_up > -player().movement_data.jump_velocity * 0.9,
			"a jump just after the edge is a full jump, not a glide (up speed %.0f)" % fastest_up)
	await clear()


func test_the_updraft_lifts_only_a_glider_onto_the_ledge() -> void:
	level = await load_level(DEMO)
	player().abilities.set_all(DASH)
	await place(UPDRAFT_FLOOR)
	await between_ticks()
	press("move_up")
	press("move_right")
	var highest := 0.0
	for tick in 120:
		await get_tree().physics_frame
		highest = minf(highest, player().global_position.y)
	metric("updraft_jump_top", highest)
	check(highest > LEDGE_TOP, "a plain jump in the updraft stays below the ledge (top %.0f)" % highest)
	await release_inputs()

	player().abilities.set_all(DASH | GLIDE)
	await place(UPDRAFT_FLOOR)
	await _glide_from_the_ground()
	var glide_top := 0.0
	for tick in 120:
		await get_tree().physics_frame
		glide_top = minf(glide_top, player().global_position.y)
	metric("updraft_glide_top", glide_top)
	check(glide_top < LEDGE_TOP - 8.0, "the updraft carries a glider above the ledge (top %.0f)" % glide_top)
	press("move_right")
	var landed := await ticks_until(func() -> bool: return player().is_on_floor(), 240)
	var at := player().global_position
	check(landed > 0 and at.x > LEDGE_LEFT and absf(at.y - LEDGE_TOP) < 4.0, "the glider lands on the ledge (at %s)" % at)
	await clear()


func test_the_glide_is_recorded_for_ghosts_and_echoes() -> void:
	await arena(GLIDE | DASH | SLAM)
	for anim in [&"dash", &"glide", &"slam"]:
		check(player().animated_sprite_2d.sprite_frames.has_animation(anim), "the player has a %s animation" % anim)
	var recorder: GhostRecorder = level.get_ghost_recorder()
	await _glide_from_the_ground()
	await physics_frames(10)
	check(recorder.run.anim_at(recorder.run.sample_count() - 1) == "glide", "the ghost recorder samples the glide")
	await clear()


func _glide_into_a_wall(wall_x: float) -> void:
	solid(ORIGIN + Vector2(wall_x, -300.0), Vector2(32.0, 700.0))
	await place(ORIGIN + Vector2(-60.0, -400.0), 2)
	press("move_right")
	await between_ticks()
	press("move_up")
	await ticks_until(func() -> bool: return state() == &"GLIDE", 90)


func _press_away_and_jump() -> void:
	await between_ticks()
	release("move_right")
	press("move_left")
	await physics_frames(2)


func test_a_glide_into_a_wall_wall_jumps() -> void:
	await arena(GLIDE)
	for late in [0, 3]:
		await _glide_into_a_wall(60.0)
		var touched := await ticks_until(func() -> bool: return player().is_on_wall_only(), 240)
		check(touched > 0 and state() == &"GLIDE", "the glide reaches the wall (state %s)" % state())
		await physics_frames(late)
		await _press_away_and_jump()
		var data := player().movement_data
		check(player().velocity.x < -data.speed / 1.7 * 0.8 and player().velocity.y < data.jump_velocity * 0.7 * 0.8,
				"a press %d ticks after wall contact while gliding wall-jumps (%s)" % [late, player().velocity])
		check(state() == &"JUMP", "the wall jump leaves the glide (state %s)" % state())
		await release_inputs()
	await clear()


func test_a_glide_away_from_a_wall_does_not_wall_jump() -> void:
	await arena(GLIDE)
	await _glide_into_a_wall(600.0)
	await physics_frames(5)
	check(state() == &"GLIDE" and not player().is_on_wall(), "the glide is clear of the wall (state %s)" % state())
	await _press_away_and_jump()
	check(player().velocity.y >= 0.0 and state() == &"GLIDE", "no wall, no jump (%s, state %s)" % [player().velocity, state()])
	await clear()
