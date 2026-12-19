extends "res://tests/cases/rope_test.gd"

const LONG_COUNTS := [20, 40, 60]
const LINK_LIMIT := 0.005
const SETTLE_TICKS := 1800


func test_long_free_rope_settles_and_sleeps() -> void:
	for count in LONG_COUNTS:
		await build_arena(count)
		_nudge(4.0)
		var worst := 0.0
		var lowest_tail := INF
		var asleep_at := -1
		var finite := true
		for tick in SETTLE_TICKS:
			await physics_frames(1)
			worst = maxf(worst, _link_error())
			var points := rope.point_positions()
			lowest_tail = minf(lowest_tail, points[-1].y - anchor_position().y)
			for point in points:
				finite = finite and point.is_finite()
			if rope.is_asleep():
				asleep_at = tick
				break
		var key := "links_%d_" % count
		metric(key + "max_link_error_pct", snappedf(worst * 100.0, 0.001))
		metric(key + "highest_tail_below_anchor_px", snappedf(lowest_tail, 0.1))
		metric(key + "asleep_after_s", snappedf(asleep_at / 60.0, 0.01))
		check(finite, "%d links: a point became infinite or NaN" % count)
		check(worst <= LINK_LIMIT, "%d links: a link changed length by %.2f %%" % [count, worst * 100.0])
		check(lowest_tail > 0.8 * count * rope.segment_spacing, "%d links: a light push threw the tail up to %.1f px below the anchor" % [count, lowest_tail])
		check(asleep_at >= 0, "%d links: the rope never came to rest" % count)
	free_arena()


func test_long_rope_tail_after_a_jump_off() -> void:
	await build_arena(60)
	await attach_at_bottom()
	for tick in 420:
		pump()
		await physics_frames(1)
	stop_pumping()
	await press_for_one_frame("jump_off_rope")
	var lowest_tail := INF
	var worst := 0.0
	var asleep_at := -1
	for tick in SETTLE_TICKS:
		await physics_frames(1)
		worst = maxf(worst, _link_error())
		lowest_tail = minf(lowest_tail, rope.point_positions()[-1].y - anchor_position().y)
		if rope.is_asleep():
			asleep_at = tick
			break
	metric("highest_tail_below_anchor_px", snappedf(lowest_tail, 0.1))
	metric("max_link_error_pct", snappedf(worst * 100.0, 0.001))
	metric("asleep_after_s", snappedf(asleep_at / 60.0, 0.01))
	check(lowest_tail > 0.0, "the released tail flew %.1f px above the anchor" % -lowest_tail)
	check(worst <= LINK_LIMIT, "a link changed length by %.2f %%" % (worst * 100.0))
	check(asleep_at >= 0, "the released rope never came to rest")
	free_arena()


func test_long_rope_tail_below_the_hands_holds_together() -> void:
	await build_arena(60)
	await spawn_player(anchor_position() + Vector2(0.0, 60.0 + Rope.GRIP_HEIGHT))
	await press_for_one_frame("attach_rope")
	await physics_frames(2)
	if not check(rope.is_held(), "the player did not grab near the top"):
		free_arena()
		return
	var worst := 0.0
	var finite := true
	for tick in 600:
		pump()
		await physics_frames(1)
		worst = maxf(worst, _link_error())
		for point in rope.point_positions():
			finite = finite and point.is_finite()
	stop_pumping()
	metric("max_link_error_pct", snappedf(worst * 100.0, 0.001))
	check(finite, "a point became infinite or NaN")
	check(worst <= LINK_LIMIT, "a link of the tail changed length by %.2f %%" % (worst * 100.0))
	free_arena()


func test_long_ropes_pump_up_like_short_ones_and_stay_under_the_cap() -> void:
	for count in [10, 20, 40, 60]:
		await build_arena(count)
		await attach_at_bottom()
		var gravity := rope.swing_gravity(swinger).length()
		var cap := rope.settings.max_swing_angle
		var cap_speed := sqrt(2.0 * gravity * rope.max_held_length() * (1.0 - cos(deg_to_rad(cap))))
		var amplitudes: Array[float] = []
		var largest := 0.0
		var last_sign := 0
		var top_speed := 0.0
		var reached_at := -1
		for tick in 900:
			pump()
			await physics_frames(1)
			top_speed = maxf(top_speed, swinger.velocity.length())
			largest = maxf(largest, absf(hands_angle()))
			if reached_at < 0 and largest >= cap - 2.0:
				reached_at = tick
			var motion_sign := 0 if absf(grip_velocity().x) < TURN_DEADBAND else int(signf(grip_velocity().x))
			if motion_sign != 0 and motion_sign != last_sign:
				if last_sign != 0:
					amplitudes.append(largest)
					largest = 0.0
				last_sign = motion_sign
		stop_pumping()
		var key := "links_%d_" % count
		metric(key + "seconds_to_full_swing", snappedf(reached_at / 60.0, 0.01))
		metric(key + "top_speed_px_s", snappedf(top_speed, 0.1))
		metric(key + "first_half_swings_deg", ", ".join(amplitudes.slice(0, 4).map(func(a): return "%.1f" % a)))
		check(amplitudes.size() >= 3 and amplitudes[2] >= cap - 2.0, "%d links: three pumped half swings did not reach the cap: %s" % [count, amplitudes])
		check(amplitudes.max() <= cap + 2.0, "%d links: pumping went past the cap: %s" % [count, amplitudes])
		check(top_speed <= cap_speed * 1.02, "%d links: top speed %.1f px/s is over the cap's %.1f px/s" % [count, top_speed, cap_speed])
	free_arena()


func test_link_error_and_cost_at_60_links() -> void:
	await build_arena(60)
	rope.process_mode = Node.PROCESS_MODE_DISABLED
	_nudge(4.0)
	var free_cost := 0
	var free_worst := 0.0
	for tick in 300:
		await physics_frames(1)
		var start := Time.get_ticks_usec()
		rope._physics_process(1.0 / 60.0)
		free_cost += Time.get_ticks_usec() - start
		free_worst = maxf(free_worst, _link_error())
	rope.process_mode = Node.PROCESS_MODE_INHERIT
	await build_arena(60)
	await attach_at_bottom()
	var held_worst := 0.0
	for tick in 300:
		pump()
		await physics_frames(1)
		held_worst = maxf(held_worst, _link_error())
	stop_pumping()
	var usec := float(free_cost) / 300.0
	metric("free_usec_per_tick", snappedf(usec, 0.1))
	metric("free_max_link_error_pct", snappedf(free_worst * 100.0, 0.001))
	metric("held_max_link_error_pct", snappedf(held_worst * 100.0, 0.001))
	check(free_worst <= LINK_LIMIT, "a free link changed length by %.2f %%" % (free_worst * 100.0))
	check(held_worst <= LINK_LIMIT, "a held rope link changed length by %.2f %%" % (held_worst * 100.0))
	check(usec < 2000.0, "a free 60-link rope costs %.0f us per tick" % usec)
	free_arena()


func test_a_pushed_long_rope_settles_the_same_at_120_ticks() -> void:
	var seconds := {}
	for ticks in [60, 120]:
		Engine.physics_ticks_per_second = ticks
		await build_arena(20)
		_nudge(240.0 / ticks)
		var frames := 0
		while not rope.is_asleep() and frames < 30 * ticks:
			await physics_frames(1)
			frames += 1
		seconds[ticks] = float(frames) / ticks
		free_arena()
	Engine.physics_ticks_per_second = 60
	metric("asleep_after_s_at_60", snappedf(seconds[60], 0.01))
	metric("asleep_after_s_at_120", snappedf(seconds[120], 0.01))
	check(absf(seconds[120] - seconds[60]) <= 0.1 * seconds[60],
			"a rope pushed at 120 ticks/s slept after %.2f s, at 60 after %.2f s" % [seconds[120], seconds[60]])


func _nudge(bottom_speed_per_tick: float) -> void:
	var per_tick := PackedVector2Array()
	for i in rope.segment_count + 1:
		per_tick.append(Vector2(bottom_speed_per_tick, 0.0) * float(i) / rope.segment_count)
	rope.nudge(per_tick)


func _link_error() -> float:
	var worst := rope.max_link_error()
	var points := rope.point_positions()
	var held_link := int(floor(rope.held_length() / rope.segment_spacing)) if rope.is_held() else -1
	for i in points.size() - 1:
		if i == held_link:
			continue
		worst = maxf(worst, absf(points[i].distance_to(points[i + 1]) - rope.segment_spacing) / rope.segment_spacing)
	return worst
