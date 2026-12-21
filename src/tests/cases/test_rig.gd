extends AbilityTest


func _mode() -> StringName:
	return player().get_node("Rig/Modes").current_state.state_name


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


func test_two_bone_joint_keeps_segment_lengths_and_bends_forward() -> void:
	var hip := Vector2.ZERO
	var ankle := Vector2(1.0, 3.0)
	var knee := TwoBone.joint(hip, ankle, 2.0, 2.0, Vector2.RIGHT)
	check(is_equal_approx(hip.distance_to(knee), 2.0), "thigh keeps its length (%s)" % hip.distance_to(knee))
	check(is_equal_approx(knee.distance_to(ankle), 2.0), "shin keeps its length (%s)" % knee.distance_to(ankle))
	check(knee.x > 0.5, "the knee bends towards the bend side (%s)" % knee)
	var stretched := TwoBone.joint(hip, Vector2(0.0, 9.0), 2.0, 2.0, Vector2.RIGHT)
	check(absf(stretched.x) < 0.01, "a straight limb stays straight (%s)" % stretched)
