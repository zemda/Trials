extends AbilityTest

const FOOT_TOLERANCE := 4.0
const TICK := 1.0 / 60.0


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
	var pose := RigPose.new()
	pose.facing = 1.0
	pose.points[RigPose.GRID] = Vector2.ZERO
	pose.points[RigPose.TORSO] = Vector2(-4.5, -6.5) * RigPose.PIXEL
	pose.points[RigPose.FOOT_NEAR] = Vector2(1.5, -3.5) * RigPose.PIXEL
	pose.points[RigPose.FOOT_FAR] = Vector2(-1.5, -0.5) * RigPose.PIXEL
	var torso := Rect2i(RigPainter._cell(pose, Vector2.ZERO, pose.points[RigPose.TORSO]), Vector2i(10, 5))
	var hips: Array[Vector2i] = [Vector2i(1, -3), Vector2i(-2, -3)]
	var feet: Array[Vector2i] = RigPainter._feet(pose, Vector2.ZERO, torso, hips, RigPainter.DEFAULT_LEGS)
	for i in 2:
		check(feet[i].y >= torso.end.y, "foot %d (%s) stays clear of torso (%s)" % [i, feet[i], torso])


func test_two_bone_joint_keeps_segment_lengths_and_bends_forward() -> void:
	var hip := Vector2.ZERO
	var ankle := Vector2(1.0, 3.0)
	var knee := TwoBone.joint(hip, ankle, 2.0, 2.0, Vector2.RIGHT)
	check(is_equal_approx(hip.distance_to(knee), 2.0), "thigh keeps its length (%s)" % hip.distance_to(knee))
	check(is_equal_approx(knee.distance_to(ankle), 2.0), "shin keeps its length (%s)" % knee.distance_to(ankle))
	check(knee.x > 0.5, "the knee bends towards the bend side (%s)" % knee)
	var stretched := TwoBone.joint(hip, Vector2(0.0, 9.0), 2.0, 2.0, Vector2.RIGHT)
	check(absf(stretched.x) < 0.01, "a straight limb stays straight (%s)" % stretched)


func test_gripping_hands_are_drawn_above_the_lines_they_hold() -> void:
	var gripping := RigPose.new()
	gripping.gripping[1] = 1
	var shown := RigPose.new()
	shown.blend(RigPose.new(), gripping, 0.5)
	check(shown.gripping[1] == 1 and shown.gripping[0] == 0, "a blended pose keeps which hands grip")
	var grip_z: int = RigView.GripLayer.Z
	for path in ["res://nodes/environment/world/rope/Rope.tscn", "res://nodes/environment/world/chain/Chain.tscn"]:
		var line := (load(path) as PackedScene).instantiate() as Node2D
		check(line.z_index > 1 and line.z_index < grip_z, "%s sits between the body and the hands" % path)
		line.free()
	var hook_line := preload("res://nodes/grappling_hook/hook_line.gd")
	check(hook_line.ROPE_Z > 1 and hook_line.ROPE_Z < grip_z, "the hook line sits between the body and the hands")


func test_a_held_line_runs_through_both_hands_and_past_the_face() -> void:
	var input := MotionInput.new()
	input.position = Vector2(100.0, 200.0)
	var end := input.position + Vector2(0.0, -15.0)
	for facing in [1.0, -1.0]:
		for up in [Vector2.UP, Vector2(0.5, -1.0).normalized(), Vector2(-0.5, -1.0).normalized()]:
			var intent := RigIntent.new()
			intent.facing = facing
			LineMode.hold_line(intent, input, end, up)
			for i in 2:
				var off_line := absf((intent.hands[i] - end).cross(up))
				check(off_line < 0.01 and intent.gripping[i] == 1, "hand %d grips the line (%s, %s)" % [i, facing, up])
			var middle: float = input.position.x + intent.shift.x
			var head_y: float = input.position.y + intent.shift.y + RigBody.FLOOR.y + (RigBody.HEAD_CELL.y + 4.0) * RigBody.PIXEL
			var line_x: float = end.x + up.x * (head_y - end.y) / up.y
			check((line_x - middle) * facing >= 6.0 * RigBody.PIXEL, "the line passes in front of the face (%s, %s)" % [facing, up])


func test_the_walk_resource_drives_steps_and_drawing() -> void:
	await arena(0)
	var rig: PlayerRig = player().get_node("Rig")
	var legs: Resource = preload("res://nodes/player/rig/legs/cycle.tres")
	check(rig.legs == legs, "the cycle walk is the default")
	check(rig.body.legs.stepper.settings == legs.gait and rig.body.pose.legs == legs, "it drives the steps and the drawing")
	press("move_right")
	await physics_frames(Engine.physics_ticks_per_second / 2)
	release("move_right")
	var planted := 0
	for foot in rig.body.legs.stepper.feet:
		planted += 1 if foot.planted or foot.swinging else 0
	check(planted == 2, "the walk steps (%d feet on the ground or stepping)" % planted)


func test_the_figure_stays_one_piece_in_every_move() -> void:
	await arena(0)
	var at := ORIGIN + Vector2(400.0, -RigBody.FLOOR.y)
	solid(at + Vector2(-60.0, -100.0), Vector2(16.0, 200.0))
	var rig: PlayerRig = add(preload("res://nodes/player/rig/player_rig.tscn").instantiate(), at)
	var takes := {
		"run": _run_take.bind(at),
		"jump": _jump_take.bind(at),
		"glide": _glide_take.bind(at + Vector2(0.0, -80.0)),
		"wall": _wall_take.bind(at + Vector2(-45.0, -60.0)),
		"rope": _swing_take.bind(at + Vector2(0.0, -90.0), true),
		"grapple": _swing_take.bind(at + Vector2(0.0, -90.0), false),
		"throw": _throw_take.bind(at),
	}
	for take: String in takes:
		var steps: Array = takes[take].call()
		var first: Dictionary = steps[0]
		rig.reset_pose(first.position, 1.0)
		var broken := 0
		var picture := ""
		for tick in steps.size():
			_play(rig, steps[tick], tick)
			var mask := CellMask.new()
			RigPainter.draw(mask, rig.body.pose)
			RigPainter.draw_grip(mask, rig.body.pose)
			if mask.pieces().size() != 1:
				broken += 1
				if picture.is_empty():
					picture = "tick %d:\n%s" % [tick, mask.picture()]
		check(broken == 0, "%s: the figure is one piece (%d of %d ticks broken)\n%s" % [take, broken, steps.size(), picture])


func test_running_arms_take_turns_swinging_out() -> void:
	await arena(0)
	var at := ORIGIN + Vector2(400.0, -RigBody.FLOOR.y)
	var rig: PlayerRig = add(preload("res://nodes/player/rig/player_rig.tscn").instantiate(), at)
	var swing: Resource = rig.arm_swing
	var steps := _run_take(at).slice(0, 90)
	steps.push_front(_ground(at, Vector2.ZERO))
	rig.reset_pose(at, 1.0)
	_play(rig, steps[0], 0)
	var shapes: Array[PackedVector2Array] = rig.body.pose.arm_shapes
	check(shapes[0] == swing.rest() and shapes[1] == swing.rest(), "standing, both arms hang")
	check(not rig.body.pose.turned, "standing, the figure faces us")
	var out := [0, 0]
	var together := 0
	for tick in range(1, steps.size()):
		_play(rig, steps[tick], tick)
		shapes = rig.body.pose.arm_shapes
		var furthest: Array[bool] = [shapes[0] == swing.run[-1], shapes[1] == swing.run[-1]]
		for i in 2:
			out[i] += 1 if furthest[i] else 0
		together += 1 if furthest[0] and furthest[1] else 0
	check(rig.body.pose.turned, "running, the figure is side-on")
	check(out[0] > 0 and out[1] > 0 and together == 0, "each arm swings furthest forward, "
		+ "in turns (%s ticks out, %d together)" % [out, together])


func test_the_figure_is_side_on_only_while_it_goes_sideways() -> void:
	await arena(0)
	var at := ORIGIN + Vector2(400.0, -80.0)
	var rig: PlayerRig = add(preload("res://nodes/player/rig/player_rig.tscn").instantiate(), at)
	var takes := {"wall": _wall_take(at), "rope": _swing_take(at, true), "grapple": _swing_take(at, false),
		"glide": _glide_take(at)}
	for take: String in takes:
		var steps: Array = takes[take]
		rig.reset_pose(steps[0].position, 1.0)
		var facing_us := 0
		for tick in steps.size():
			_play(rig, steps[tick], tick)
			facing_us += 0 if rig.body.pose.turned else 1
		check(facing_us == 0, "%s: side-on all the way (%d ticks facing us)" % [take, facing_us])
		var still: Dictionary = steps[-1].duplicate()
		still.velocity = Vector2.ZERO
		still.steer = 0.0
		still.wall = 0.0
		for tick in 30:
			_play(rig, still, steps.size() + tick)
		var on_line: bool = still.on_rope or still.hook == MotionInput.Hook.ATTACHED
		check(rig.body.pose.turned == on_line, "%s: stays side-on on a line, else faces us once nothing moves it "
			% take + "sideways")


func test_a_swing_keeps_the_side_it_grabbed_the_line_on() -> void:
	await arena(0)
	var at := ORIGIN + Vector2(400.0, -80.0)
	var rig: PlayerRig = add(preload("res://nodes/player/rig/player_rig.tscn").instantiate(), at)
	for rope: bool in [true, false]:
		var steps := _swing_take(at, rope)
		var before: Dictionary = _ground(steps[0].position, Vector2.ZERO)
		before.on_floor = false
		rig.reset_pose(before.position, -1.0)
		_play(rig, before, 0)
		var still: Dictionary = steps[-1].duplicate()
		still.velocity = Vector2.ZERO
		for tick in 80:
			steps.append(still.duplicate())
		var turns := 0
		var jump := 0.0
		var facing_us := 0
		for tick in steps.size():
			var step: Dictionary = steps[tick]
			step.steer = 0.0 if tick >= 120 and tick < 160 else 1.0 if tick % 20 < 10 else -1.0
			var facing := rig.body.facing
			var shift := rig.intent.shift.x
			_play(rig, step, tick + 1)
			if tick > 0:
				turns += 1 if rig.body.facing != facing else 0
				jump = maxf(jump, absf(rig.intent.shift.x - shift))
			facing_us += 0 if rig.body.pose.turned else 1
		var line := "rope" if rope else "hook line"
		check(turns == 0, "%s: the facing holds through the swing and the hang (%d turns)" % [line, turns])
		check(facing_us == 0, "%s: side-on from grab to release (%d ticks facing us)" % [line, facing_us])
		check(jump < RigBody.PIXEL * 2.0, "%s: the figure never jumps across the line (%.1f px in a tick)" % [line, jump])


func _play(rig: PlayerRig, step: Dictionary, tick: int) -> void:
	var input: MotionInput = rig.input
	var velocity: Vector2 = step.get("velocity", Vector2.ZERO)
	input.acceleration = (velocity - input.velocity) / TICK
	input.velocity = velocity
	input.tick = tick
	for key in step:
		input.set(key, step[key])
	rig.step(TICK)


func _ground(position: Vector2, velocity: Vector2) -> Dictionary:
	return {"position": position, "velocity": velocity, "on_floor": true, "wall": 0.0, "ability": &"",
		"on_rope": false, "hook": MotionInput.Hook.NONE, "steer": signf(velocity.x)}


func _run_take(at: Vector2) -> Array:
	var steps := []
	var position := at
	var speed := 0.0
	for tick in 150:
		var target := 220.0 if tick < 90 else (0.0 if tick < 110 else -220.0)
		speed = move_toward(speed, target, 1500.0 * TICK)
		position.x += speed * TICK
		steps.append(_ground(position, Vector2(speed, 0.0)))
	return steps


func _jump_take(at: Vector2) -> Array:
	var steps := [_ground(at, Vector2.ZERO)]
	var position := at
	var velocity := Vector2(150.0, -330.0)
	for tick in 60:
		velocity.y += 900.0 * TICK
		position += velocity * TICK
		var landed := position.y >= at.y
		position.y = minf(position.y, at.y)
		var step := _ground(position, velocity)
		step.on_floor = landed
		step.steer = 1.0
		steps.append(step)
	return steps


func _glide_take(at: Vector2) -> Array:
	var steps := []
	for tick in 60:
		var step := _ground(at + Vector2(tick * 2.5, tick * 0.8), Vector2(150.0, 50.0))
		step.on_floor = false
		step.ability = &"GLIDE"
		steps.append(step)
	return steps


func _wall_take(at: Vector2) -> Array:
	var steps := []
	for tick in 50:
		var step := _ground(at + Vector2(0.0, tick), Vector2(0.0, 60.0))
		step.on_floor = false
		step.wall = -1.0
		step.steer = -1.0
		steps.append(step)
	return steps


func _swing_take(pivot: Vector2, rope: bool) -> Array:
	var steps := []
	var length := 70.0
	var previous := Vector2.INF
	for tick in 120:
		var angle := 0.7 * sin(tick * 0.06)
		var hold := pivot + Vector2(sin(angle), cos(angle)) * length
		var position := hold + Vector2(0.0, 15.0 if rope else 13.0)
		var velocity := Vector2.ZERO if previous == Vector2.INF else (position - previous) / TICK
		previous = position
		var step := _ground(position, velocity)
		step.on_floor = false
		step.steer = 1.0 if tick < 60 else -1.0
		if rope:
			step.on_rope = true
			step.rope_grip = hold
			step.rope_up = (pivot - hold).normalized()
		else:
			step.hook = MotionInput.Hook.ATTACHED
			step.hook_from = hold
			step.hook_to = pivot
		steps.append(step)
	return steps


func _throw_take(at: Vector2) -> Array:
	var steps := []
	var from := at + Vector2(0.0, -13.0)
	for tick in 50:
		var step := _ground(at, Vector2.ZERO)
		step.hook_from = from
		if tick >= 5 and tick < 20:
			step.hook = MotionInput.Hook.FLYING
			step.hook_to = from + Vector2(1.0, -1.0) * (tick - 4) * 12.0
		elif tick >= 20:
			step.hook = MotionInput.Hook.ATTACHED
			step.hook_to = from + Vector2(120.0, -120.0)
		steps.append(step)
	return steps
