extends AbilityTest

const FOOT_TOLERANCE := 4.0


func _mode() -> StringName:
	return player().get_node("Rig/Modes").current_state.state_name


func _surface_error(foot: Vector2) -> float:
	var query := PhysicsRayQueryParameters2D.create(foot - Vector2(0.0, 20.0), foot + Vector2(0.0, 20.0), 1)
	var hit := player().get_world_2d().direct_space_state.intersect_ray(query)
	return INF if hit.is_empty() else absf(hit.position.y - foot.y)


func test_the_rig_follows_the_player_and_its_abilities() -> void:
	await arena(DASH | GLIDE | SLAM)
	check(_mode() == &"GROUND", "standing on the floor")
	press("move_right")
	await tap(AbilityInputs.DASH)
	await ticks_until(func() -> bool: return state() == &"DASH", 5)
	await physics_frames(1)
	check(_mode() == &"DASH", "dashing")
	await ticks_until(func() -> bool: return state() != &"DASH", 30)
	release("move_right")
	await jump_to_apex()
	press("move_up")
	await ticks_until(func() -> bool: return state() == &"GLIDE", 40)
	await physics_frames(1)
	check(_mode() == &"GLIDE", "gliding")
	release("move_up")
	await tap(AbilityInputs.SLAM)
	await ticks_until(func() -> bool: return state() == &"SLAM", 20)
	await physics_frames(1)
	check(_mode() == &"SLAM", "diving")
	await ticks_until(func() -> bool: return state() == &"SLAM_LAND", 90)
	await physics_frames(1)
	check(_mode() == &"SLAM_LAND", "landing from a slam")
	await clear()


func test_feet_follow_a_slope() -> void:
	await arena(0)
	var ramp := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	shape.polygon = PackedVector2Array([Vector2(0, 0), Vector2(520, -300), Vector2(520, 0)])
	ramp.add_child(shape)
	add(ramp, ORIGIN + Vector2(100.0, 0.0))
	var rig: PlayerRig = player().get_node("Rig")
	press("move_right")
	var worst := 0.0
	for tick in 120:
		await get_tree().physics_frame
		if player().is_on_floor() and player().global_position.x > 130.0:
			for foot in rig.body.legs.feet:
				worst = maxf(worst, _surface_error(foot))
	release("move_right")
	await physics_frames(30)
	for foot in rig.body.legs.feet:
		worst = maxf(worst, _surface_error(foot))
	check(player().global_position.x > 200.0, "the player climbed the ramp")
	check(worst < FOOT_TOLERANCE, "feet stay on the slope, off by up to %.1f px" % worst)
	await clear()
