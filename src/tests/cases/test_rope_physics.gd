extends "res://tests/cases/rope_test.gd"
## Behaviour of the swinging rope in an empty arena: pendulum period, energy,
## link lengths, pumping, climbing, release, walls, grabbing and letting go.

const SEGMENTS := 10
## The rope may not change a link's length by more than this share of its rest length.
const LINK_TOLERANCE := 0.05


func test_free_swing_period_matches_a_pendulum() -> void:
	for target_length in [54.0, 30.0]:
		await build_arena(SEGMENTS)
		await attach_at_bottom()
		await _climb_to(target_length)
		# A short push gives a small swing, where the pendulum formula holds best.
		_hold_direction(1)
		await physics_frames(5)
		stop_pumping()
		await physics_frames(30)

		var crossings: Array[float] = []
		var amplitude := 0.0
		var previous := hands_angle()
		for frame in 600:
			await physics_frames(1)
			var angle := hands_angle()
			amplitude = maxf(amplitude, absf(angle))
			if previous < 0.0 and angle >= 0.0:
				crossings.append(frame - 1 + (-previous) / (angle - previous))
			previous = angle
		if not check(crossings.size() >= 4, "too few swings at length %.0f" % target_length):
			continue
		var period := (crossings[-1] - crossings[0]) / (crossings.size() - 1) / 60.0
		var gravity := rope.swing_gravity(swinger).length()
		var small_angle_period := TAU * sqrt(target_length / gravity)
		var theta := deg_to_rad(amplitude)
		var ideal := small_angle_period * (1.0 + theta * theta / 16.0 + 11.0 * pow(theta, 4.0) / 3072.0)
		var error := absf(period - ideal) / ideal
		var key := "length_%d" % int(target_length)
		metric(key + "_period_s", snappedf(period, 0.001))
		metric(key + "_ideal_period_s", snappedf(ideal, 0.001))
		metric(key + "_amplitude_deg", snappedf(amplitude, 0.1))
		metric(key + "_period_error_pct", snappedf(error * 100.0, 0.01))
		check(error <= 0.15, "period %.3f s is not within 15 %% of the ideal %.3f s at length %.0f" % [period, ideal, target_length])
	free_arena()


func test_free_swing_never_gains_energy() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	for frame in 240:
		pump()
		await physics_frames(1)
	stop_pumping()

	# Height of every turning point for 15 s without input.
	var peaks: Array[float] = []
	var last_sign := 0
	var highest := 0.0
	for frame in 900:
		await physics_frames(1)
		highest = maxf(highest, hands_height())
		var velocity_x := grip_velocity().x
		var motion_sign := 0 if absf(velocity_x) < TURN_DEADBAND else int(signf(velocity_x))
		if motion_sign != 0 and motion_sign != last_sign:
			if last_sign != 0:
				peaks.append(highest)
			highest = 0.0
			last_sign = motion_sign
	if not check(peaks.size() >= 10, "the swing stopped turning (%d turns)" % peaks.size()):
		return
	var worst_gain := -INF
	var worst_drop := 0.0
	for i in range(1, peaks.size()):
		worst_gain = maxf(worst_gain, peaks[i] - peaks[i - 1])
		worst_drop = maxf(worst_drop, (peaks[i - 1] - peaks[i]) / peaks[i - 1])
	metric("first_peak_height_px", snappedf(peaks[0], 0.01))
	metric("last_peak_height_px", snappedf(peaks[-1], 0.01))
	metric("turns_in_15s", peaks.size())
	metric("largest_gain_between_turns_px", snappedf(worst_gain, 0.001))
	metric("largest_drop_between_turns_pct", snappedf(worst_drop * 100.0, 0.01))
	check(worst_gain <= 0.1, "a free swing rose %.3f px higher than the turn before" % worst_gain)
	check(peaks[-1] >= 0.5 * peaks[0], "the swing died out too fast: %.1f px -> %.1f px in 15 s" % [peaks[0], peaks[-1]])
	check(worst_drop <= 0.05, "one turn lost %.1f %% of the height" % (worst_drop * 100.0))
	free_arena()


func test_links_keep_their_length() -> void:
	await build_arena(SEGMENTS)
	var worst := {"free rope at rest": 0.0, "held at rest": 0.0, "hard pumping": 0.0,
			"climbing": 0.0, "after release": 0.0}
	for frame in 60:
		await physics_frames(1)
		worst["free rope at rest"] = maxf(worst["free rope at rest"], _link_error())

	await attach_at_bottom()
	for frame in 60:
		await physics_frames(1)
		worst["held at rest"] = maxf(worst["held at rest"], _link_error())

	for frame in 240:
		pump()
		await physics_frames(1)
		worst["hard pumping"] = maxf(worst["hard pumping"], _link_error())

	for action in [&"climb_rope_up", &"climb_rope_down", &"climb_rope_up"]:
		press(action)
		for frame in 40:
			pump()
			await physics_frames(1)
			worst["climbing"] = maxf(worst["climbing"], _link_error())
		release(action)
	stop_pumping()

	await press_for_one_frame("jump_off_rope")
	for frame in 180:
		await physics_frames(1)
		worst["after release"] = maxf(worst["after release"], _link_error())

	for phase in worst:
		metric("max_link_error_pct_" + String(phase).replace(" ", "_"), snappedf(worst[phase] * 100.0, 0.001))
		check(worst[phase] <= LINK_TOLERANCE, "%s: a link changed length by %.1f %%" % [phase, worst[phase] * 100.0])
	free_arena()


func test_free_rope_hangs_still_and_sleeps() -> void:
	await build_arena(SEGMENTS)
	var before := rope.point_positions()
	await physics_frames(120)
	var after := rope.point_positions()
	var drift := 0.0
	for i in before.size():
		drift = maxf(drift, before[i].distance_to(after[i]))
	metric("rest_drift_px", snappedf(drift, 0.0001))
	check(drift < 0.01, "a rope at rest drifted %.4f px" % drift)
	check(rope._asleep, "a rope at rest keeps simulating")


func test_pumping_in_rhythm_builds_the_swing() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	var amplitudes := await _amplitudes_while(6, false)
	metric("amplitude_per_half_swing_deg", ", ".join(amplitudes.map(func(a): return "%.1f" % a)))
	for i in range(1, amplitudes.size()):
		if amplitudes[i - 1] < rope.settings.max_swing_angle - 1.0:
			check(amplitudes[i] > amplitudes[i - 1] + 1.0, "half swing %d did not grow: %s" % [i, amplitudes])
	check(amplitudes[-1] >= rope.settings.max_swing_angle - 2.0, "pumping did not reach the cap: %s" % [amplitudes])
	check(amplitudes.max() <= rope.settings.max_swing_angle + 2.0, "pumping went past the cap: %s" % [amplitudes])
	free_arena()


func test_pumping_against_the_rhythm_brakes() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	await _amplitudes_while(5, false)
	var amplitudes := await _amplitudes_while(4, true)
	metric("amplitude_per_half_swing_deg", ", ".join(amplitudes.map(func(a): return "%.1f" % a)))
	for i in range(1, amplitudes.size()):
		check(amplitudes[i] < amplitudes[i - 1] - 1.0, "braking half swing %d did not shrink: %s" % [i, amplitudes])
	free_arena()


func test_climbing_is_smooth_at_the_set_speed() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	await physics_frames(10)
	var speed: float = rope.settings.climb_speed
	# Up from the bottom, then part of the way back, staying clear of both ends.
	var held_frames := {&"climb_rope_up": 24, &"climb_rope_down": 16}
	for action in held_frames:
		var start_length := rope.held_length()
		var largest_step := 0.0
		var largest_move := 0.0
		# Input reaches the player a frame or two after the press and the release,
		# so the rate counts only the frames in which the grip moved.
		var moving_frames := 0
		var last_position := swinger.global_position
		press(action)
		for frame in held_frames[action] + 4:
			if frame == held_frames[action]:
				release(action)
			var length_before := rope.held_length()
			await physics_frames(1)
			var step := absf(rope.held_length() - length_before)
			if step > 0.0001:
				moving_frames += 1
			largest_step = maxf(largest_step, step)
			largest_move = maxf(largest_move, swinger.global_position.distance_to(last_position))
			last_position = swinger.global_position
		var climbed := absf(rope.held_length() - start_length)
		var rate := climbed / maxf(moving_frames, 1) * 60.0
		var name := String(action)
		metric(name + "_px_per_s", snappedf(rate, 0.01))
		metric(name + "_moving_frames", "%d of %d held" % [moving_frames, held_frames[action]])
		metric(name + "_largest_player_step_px", snappedf(largest_move, 0.001))
		check(absi(moving_frames - held_frames[action]) <= 2,
				"%s moved the grip on %d frames for %d held" % [name, moving_frames, held_frames[action]])
		check_near(rate, speed, speed * 0.02, name + " speed")
		check(largest_step <= speed / 60.0 + 0.001, "%s moved %.2f px along the rope in one frame" % [name, largest_step])
		check(largest_move <= speed / 60.0 + 0.5, "%s moved the player %.2f px in one frame" % [name, largest_move])

	# Holding on reaches the limits and stops there.
	press(&"climb_rope_up")
	await physics_frames(60)
	check_near(rope.held_length(), rope.min_held_length(), 0.001, "top limit")
	release(&"climb_rope_up")
	press(&"climb_rope_down")
	await physics_frames(60)
	check_near(rope.held_length(), rope.max_held_length(), 0.001, "bottom limit")
	release(&"climb_rope_down")
	free_arena()


func test_shortening_the_rope_speeds_the_swing_up() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	_hold_direction(1)
	await physics_frames(20)
	stop_pumping()
	# Climb while passing the bottom: angular momentum about the anchor stays,
	# so the hands pass the bottom faster on the shorter rope (pulling in does
	# work against the swing's centrifugal force).
	var speed_before := await _speed_at_next_bottom()
	var length_before := rope.held_length()
	press(&"climb_rope_up")
	await physics_frames(8)
	release(&"climb_rope_up")
	await physics_frames(3)
	var length_after := rope.held_length()
	var speed_after := await _speed_at_next_bottom()
	# An instant climb at the very bottom would give speed * old / new length.
	var ideal := speed_before * length_before / length_after
	metric("bottom_speed_before_px_s", snappedf(speed_before, 0.1))
	metric("bottom_speed_after_px_s", snappedf(speed_after, 0.1))
	metric("bottom_speed_after_instant_climb_px_s", snappedf(ideal, 0.1))
	metric("length_before_after_px", "%.1f -> %.1f" % [length_before, length_after])
	check(length_after < length_before - 5.0, "the climb did not shorten the rope")
	check(speed_after > speed_before * 1.1, "a shorter rope did not swing faster (%.1f -> %.1f px/s)" % [speed_before, speed_after])
	check(speed_after <= ideal * 1.02, "climbing added more speed than it can (%.1f > %.1f px/s)" % [speed_after, ideal])
	free_arena()


func test_jump_off_adds_the_jump_to_the_swing_velocity() -> void:
	var cases := {"bottom": 0.0, "upswing": 40.0, "top": -1.0}
	for case_name in cases:
		await build_arena(SEGMENTS)
		await attach_at_bottom()
		for frame in 200:
			pump()
			await physics_frames(1)
		stop_pumping()
		var release_angle: float = cases[case_name]
		# Wait for the release point on a swing to the right.
		var previous := hands_angle()
		for frame in 300:
			await physics_frames(1)
			var angle := hands_angle()
			var moving_right := grip_velocity().x > 0.0
			if release_angle >= 0.0 and moving_right and previous < release_angle and angle >= release_angle:
				break
			# Just before the turn: still rising, almost stopped.
			if release_angle < 0.0 and angle > 30.0 and grip_velocity().y < 0.0 and grip_velocity().length() < 60.0:
				break
			previous = angle

		press("jump_off_rope")
		var velocity_before := swinger.velocity
		for frame in 4:
			await physics_frames(1)
			if not rope.is_held():
				break
			velocity_before = swinger.velocity
		release("jump_off_rope")
		var velocity_after := swinger.velocity
		var expected := velocity_before + rope.jump_impulse(velocity_before)
		metric(case_name + "_swing_velocity", "(%.1f, %.1f)" % [velocity_before.x, velocity_before.y])
		metric(case_name + "_release_velocity", "(%.1f, %.1f)" % [velocity_after.x, velocity_after.y])
		check(not rope.is_held(), case_name + ": the player did not let go")
		check(velocity_after.distance_to(expected) < 0.01,
				"%s: released with %s, expected swing %s + jump %s" % [case_name, velocity_after, velocity_before, rope.jump_impulse(velocity_before)])
		match case_name:
			"bottom":
				check(velocity_after.x > 250.0, "a fast release at the bottom should go far, vx %.1f" % velocity_after.x)
			"top":
				check(absf(velocity_after.x) < 40.0 and velocity_after.y < -150.0, "a release at the top should go up, %s" % velocity_after)
	free_arena()


func test_wall_stops_the_swing() -> void:
	await build_arena(SEGMENTS)
	# A wall 40 px right of the anchor, inside the swing's reach (54 px + half the body).
	var wall_x := anchor_position().x + 40.0
	add_wall(Rect2(wall_x, anchor_position().y - 100.0, 64.0, 300.0))
	await attach_at_bottom()
	var deepest := -INF
	var contacts := 0
	var fastest_into_wall := 0.0
	var speed_before_contact := 0.0
	for frame in 300:
		pump()
		var speed_now := swinger.velocity.x
		await physics_frames(1)
		var box := player_box(swinger)
		deepest = maxf(deepest, box.end.x - wall_x)
		if swinger.is_on_wall():
			# The velocity set after the contact (for the next frame) must not keep
			# the speed the wall took away; pumping may push a little.
			contacts += 1
			speed_before_contact = maxf(speed_before_contact, speed_now)
			fastest_into_wall = maxf(fastest_into_wall, swinger.velocity.x)
	stop_pumping()
	metric("deepest_overlap_px", snappedf(deepest, 0.001))
	metric("frames_touching_wall", contacts)
	metric("fastest_speed_into_wall_before_contact_px_s", snappedf(speed_before_contact, 0.1))
	metric("fastest_speed_into_wall_after_contact_px_s", snappedf(fastest_into_wall, 0.1))
	check(contacts > 0, "the swing never reached the wall")
	check(deepest <= 0.1, "the player went %.2f px into the wall" % deepest)
	check(fastest_into_wall <= 30.0, "the player kept %.1f px/s into the wall" % fastest_into_wall)
	check(rope.is_held(), "hitting the wall should not knock the player off")
	free_arena()


func test_grab_keeps_the_incoming_velocity() -> void:
	await build_arena(SEGMENTS)
	# Fly in from the left at running speed and fall past the lower end of the rope.
	await spawn_player(anchor_position() + Vector2(-40.0, rope.max_held_length() + Rope.GRIP_HEIGHT))
	swinger.velocity = Vector2(220.0, 0.0)
	_hold_direction(1)
	var incoming := Vector2.ZERO
	var hands := Vector2.ZERO
	var pressed := false
	for frame in 60:
		if not pressed and rope.is_in_reach(swinger) and swinger.global_position.x > anchor_position().x - 4.0:
			press("attach_rope")
			pressed = true
		incoming = swinger.velocity
		hands = grip_position()
		await physics_frames(1)
		release("attach_rope")
		if rope.is_held():
			break
	stop_pumping()
	if not check(rope.is_held(), "the player did not grab the rope"):
		free_arena()
		return
	# Only the part of the velocity along the swing circle can stay; the part
	# that would stretch the rope is taken away.
	var radial := (hands - anchor_position()).normalized()
	var tangential_in := absf(incoming.dot(Vector2(radial.y, -radial.x)))
	await physics_frames(2)
	var offset := grip_position() - anchor_position()
	var tangential_after := absf(grip_velocity().dot(Vector2(offset.y, -offset.x).normalized()))
	metric("velocity_before_grab", "(%.1f, %.1f)" % [incoming.x, incoming.y])
	metric("speed_along_swing_before_grab_px_s", snappedf(tangential_in, 0.1))
	metric("speed_along_swing_after_grab_px_s", snappedf(tangential_after, 0.1))
	check(tangential_after >= 0.85 * tangential_in,
			"grabbing stopped the player (%.1f -> %.1f px/s along the swing)" % [tangential_in, tangential_after])
	check(tangential_after <= 1.15 * tangential_in,
			"grabbing sped the player up (%.1f -> %.1f px/s along the swing)" % [tangential_in, tangential_after])
	free_arena()


func test_death_lets_go_of_the_rope() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	for frame in 30:
		pump()
		await physics_frames(1)
	stop_pumping()
	swinger._on_hazard_detector_area_entered(null)
	await physics_frames(2)
	check(not rope.is_held(), "the rope still holds a dead player")
	check(swinger.fsm.current_state.state_name != &"SWINGING", "the dead player is still swinging")
	# A respawn far away must not be pulled back to the rope.
	swinger.is_dead = false
	swinger.global_position = anchor_position() + Vector2(400.0, 0.0)
	swinger.velocity = Vector2.ZERO
	await physics_frames(30)
	check(swinger.global_position.distance_to(anchor_position()) > 300.0, "the respawned player was pulled back to the rope")
	free_arena()


func test_attach_key_jumps_off_without_grabbing_again() -> void:
	await build_arena(SEGMENTS)
	await attach_at_bottom()
	await physics_frames(5)
	check(rope.is_held(), "the player did not grab the rope")
	# E is bound to both actions.
	press("attach_rope")
	press("jump_off_rope")
	await physics_frames(1)
	release("attach_rope")
	release("jump_off_rope")
	for frame in 10:
		await physics_frames(1)
		check(not rope.is_held(), "the jump-off press grabbed the rope again (frame %d)" % frame)
	free_arena()


## Climbs (holding climb up or down) until the hands hold the given length.
func _climb_to(length: float) -> void:
	await _wait_for_grab()
	var action := &"climb_rope_up" if length < rope.held_length() else &"climb_rope_down"
	press(action)
	while absf(rope.held_length() - length) > rope.settings.climb_speed / 60.0:
		await physics_frames(1)
	release(action)
	await physics_frames(30)


## Waits until the hands pass straight below the anchor and returns their speed there.
func _speed_at_next_bottom() -> float:
	var previous := hands_angle()
	for frame in 120:
		await physics_frames(1)
		var angle := hands_angle()
		if signf(angle) != signf(previous):
			return grip_velocity().length()
		previous = angle
	return 0.0


## The grab lands a frame or two after the attach press.
func _wait_for_grab() -> void:
	for frame in 5:
		if rope.is_held():
			return
		await physics_frames(1)


## Pumps for the given number of half swings and returns the largest angle of each.
func _amplitudes_while(half_swings: int, against: bool) -> Array[float]:
	var amplitudes: Array[float] = []
	var last_sign := 0
	var largest := 0.0
	var frames := 0
	while amplitudes.size() < half_swings and frames < 1200:
		if against and absf(grip_velocity().x) < TURN_DEADBAND:
			stop_pumping()
		else:
			pump(against)
		await physics_frames(1)
		frames += 1
		largest = maxf(largest, absf(hands_angle()))
		var velocity_x := grip_velocity().x
		var motion_sign := 0 if absf(velocity_x) < TURN_DEADBAND else int(signf(velocity_x))
		if motion_sign != 0 and motion_sign != last_sign:
			if last_sign != 0:
				amplitudes.append(largest)
				largest = 0.0
			last_sign = motion_sign
	stop_pumping()
	return amplitudes


## Largest link length error of the rope: its own figure (the hands split the
## held link) and, independently, every link between neighbouring points that
## does not contain the hands.
func _link_error() -> float:
	var worst := rope.max_link_error()
	var points := rope.point_positions()
	var held_link := int(floor(rope.held_length() / rope.segment_spacing)) if rope.is_held() else -1
	for i in points.size() - 1:
		if i == held_link:
			continue
		worst = maxf(worst, absf(points[i].distance_to(points[i + 1]) - rope.segment_spacing) / rope.segment_spacing)
	return worst
