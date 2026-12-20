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


func test_dash_afterimages_use_rig_snapshots_when_enabled() -> void:
	GameOptions.set_rig_enabled(true)
	await arena(DASH)
	press("move_right")
	await tap(AbilityInputs.DASH)
	await ticks_until(func() -> bool: return state() == &"DASH", 5)
	await physics_frames(4)
	release("move_right")
	var snaps := get_tree().get_nodes_in_group("debris").filter(func(n: Node) -> bool: return n is RigSnapshot)
	check(not snaps.is_empty(), "dash spawns rig snapshots when rig is enabled")
	if not snaps.is_empty():
		var snap := snaps[0] as RigSnapshot
		check(snap.pose.facing == 1.0, "snapshot keeps facing")
		check(snap.self_modulate.a <= AbilityVisuals.AFTERIMAGE_TINT.a, "snapshot is tinted translucent")
	await clear()

	GameOptions.set_rig_enabled(false)
	await arena(DASH)
	press("move_right")
	await tap(AbilityInputs.DASH)
	await ticks_until(func() -> bool: return state() == &"DASH", 5)
	await physics_frames(4)
	release("move_right")
	var off_snaps := get_tree().get_nodes_in_group("debris").filter(func(n: Node) -> bool: return n is RigSnapshot)
	var sprites := get_tree().get_nodes_in_group("debris").filter(func(n: Node) -> bool: return n is Sprite2D)
	check(off_snaps.is_empty(), "dash spawns no rig snapshots when rig is off")
	check(not sprites.is_empty(), "dash falls back to sprite afterimages when rig is off")
	GameOptions.set_rig_enabled(true)
	await clear()


func test_running_feet_take_turns_plant_and_fly() -> void:
	await arena(0)
	var rig: PlayerRig = player().get_node("Rig")
	var feet := rig.body.legs.stepper.feet
	press("move_right")
	await physics_frames(Engine.physics_ticks_per_second / 3)
	var was := [feet[0].planted, feet[1].planted]
	var at := [feet[0].position, feet[1].position]
	var flying := 0
	var slid := 0.0
	var touchdowns := 0
	var last := -1
	var alternate := true
	for tick in Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		if not feet[0].planted and not feet[1].planted:
			flying += 1
		for i in 2:
			if feet[i].planted and was[i]:
				slid = maxf(slid, feet[i].position.distance_to(at[i]))
			elif feet[i].planted:
				touchdowns += 1
				alternate = alternate and i != last
				last = i
			was[i] = feet[i].planted
			at[i] = feet[i].position
	release("move_right")
	check(touchdowns >= 6 and touchdowns <= 10, "a running step rate (%d steps/s)" % touchdowns)
	check(alternate, "the feet take turns")
	check(flying > 0, "both feet leave the ground between steps at a run")
	check(slid < 0.01, "a planted foot does not slide (%.2f px)" % slid)
	await clear()


func test_feet_stay_below_torso_on_fast_landing() -> void:
	var Painter := preload("res://nodes/player/rig/rig_painter.gd")
	var Pose := preload("res://nodes/player/rig/rig_pose.gd")
	var pose := Pose.new()
	pose.facing = 1.0
	pose.points[Pose.GRID] = Vector2.ZERO
	pose.points[Pose.TORSO] = Vector2(-4.5, -6.5) * Pose.PIXEL
	pose.points[Pose.FOOT_NEAR] = Vector2(1.5, -3.5) * Pose.PIXEL
	pose.points[Pose.FOOT_FAR] = Vector2(-1.5, -0.5) * Pose.PIXEL
	var torso: Vector2i = Painter._cell(pose, Vector2.ZERO, pose.points[Pose.TORSO])
	var feet: Array[Vector2i] = Painter._feet(pose, Vector2.ZERO, torso)
	for i in 2:
		check(feet[i].y >= torso.y + Painter.TORSO_SIZE.y, "foot %d (%s) stays clear of torso (%s)" % [i, feet[i], torso])


func test_two_bone_joint_keeps_segment_lengths_and_bends_forward() -> void:
	var Bone := preload("res://core/rig/two_bone.gd")
	var hip := Vector2.ZERO
	var ankle := Vector2(1.0, 3.0)
	var knee := Bone.joint(hip, ankle, 2.0, 2.0, Vector2.RIGHT)
	check(is_equal_approx(hip.distance_to(knee), 2.0), "thigh keeps its length (%s)" % hip.distance_to(knee))
	check(is_equal_approx(knee.distance_to(ankle), 2.0), "shin keeps its length (%s)" % knee.distance_to(ankle))
	check(knee.x > 0.5, "the knee bends towards the bend side (%s)" % knee)
	var stretched := Bone.joint(hip, Vector2(0.0, 9.0), 2.0, 2.0, Vector2.RIGHT)
	check(absf(stretched.x) < 0.01, "a straight limb stays straight (%s)" % stretched)
