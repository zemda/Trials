extends TrapTest

const SCENE := preload("res://nodes/environment/traps/crusher/crusher.tscn")
const AWAY := Vector2(900.0, -500.0)


func _stand_y(floor_y: float) -> float:
	return floor_y - 3.0


func _park_player() -> void:
	held = ORIGIN + AWAY


func _cycle(props: Dictionary = {}) -> Crusher:
	var all := {"mode": Crusher.Mode.CYCLE, "period": 3.0}
	all.merge(props, true)
	return add_trap(SCENE, Vector2.ZERO, all) as Crusher


func test_the_cycle_keeps_its_timing_for_thirty_seconds() -> void:
	await arena_begin()
	box(Rect2(-100.0, 116.0, 200.0, 20.0))
	var crusher := _cycle({"period": 6.0, "max_travel": 100.0})
	_park_player()
	await step(1860)
	var starts := crusher.slam_started_ticks
	check(starts.size() >= 4, "slammed about every period (%d slams)" % starts.size())
	var expected := crusher.period_ticks()
	var ok := starts.size() > 1
	for i in range(1, starts.size()):
		ok = ok and starts[i] - starts[i - 1] == expected
	check(ok, "every interval is exactly %d ticks" % expected)
	check(starts[0] == expected, "the first slam lands one period in (%d)" % starts[0])
	await arena_end()


func test_the_slam_history_stays_bounded() -> void:
	await arena_begin()
	box(Rect2(-100.0, 116.0, 200.0, 20.0))
	var crusher := _cycle({"period": 0.5, "warn_time": 0.05, "max_travel": 4.0, "rest_time": 0.0})
	_park_player()
	await step(60 * 60)
	check(crusher.slam_count > Crusher.SLAM_HISTORY, "it slammed more than the history holds (%d)" % crusher.slam_count)
	check(crusher.slam_started_ticks.size() <= Crusher.SLAM_HISTORY, "the history is capped (%d)" % crusher.slam_started_ticks.size())
	await arena_end()


func test_the_triggered_mode_repeats_identical_slams() -> void:
	await arena_begin()
	box(Rect2(-100.0, 116.0, 200.0, 20.0))
	var crusher := add_trap(SCENE, Vector2.ZERO, {"max_travel": 30.0, "rest_time": 0.5}) as Crusher
	held = ORIGIN + Vector2(0.0, 82.0)
	await step(1800)
	var starts := crusher.slam_started_ticks
	check(starts.size() >= 8, "it keeps slamming at a player in its path (%d)" % starts.size())
	var gaps := {}
	for i in range(1, starts.size()):
		gaps[starts[i] - starts[i - 1]] = true
	check(gaps.size() == 1, "every slam repeats on the same rhythm (%s)" % str(gaps.keys()))
	check(deaths == 0, "the player short of the reach never died")
	await arena_end()


func test_it_warns_before_it_slams_and_does_not_move_meanwhile() -> void:
	await arena_begin()
	box(Rect2(-100.0, 116.0, 200.0, 20.0))
	var crusher := _cycle({"warn_time": 0.5})
	_park_player()
	var frames := await step_until(func() -> bool: return crusher.state == Crusher.State.WARN, 400)
	check(frames > 0, "it enters the warning")
	var start := crusher.tick_count()
	await step(crusher.warn_ticks() - 2)
	check(crusher.state == Crusher.State.WARN, "still warning shortly before the slam")
	check_near(crusher.travel, 0.0, 0.001, "the block has not moved")
	await step_until(func() -> bool: return crusher.state == Crusher.State.SLAM, 20)
	check(crusher.tick_count() - start == crusher.warn_ticks(), "the slam starts exactly warn_time later")
	metric("crusher_warning_ticks", crusher.warn_ticks())
	await arena_end()


func test_it_measures_slam_and_return() -> void:
	await arena_begin()
	box(Rect2(-100.0, 116.0, 200.0, 20.0))
	var crusher := _cycle({"period": 6.0, "max_travel": 200.0})
	_park_player()
	await step_until(func() -> bool: return crusher.state == Crusher.State.SLAM, 600)
	await step_until(func() -> bool: return crusher.state == Crusher.State.REST, 120)
	check_near(crusher.travel, 100.0, 0.6, "it lands on the floor (travel %.2f)" % crusher.travel)
	metric("crusher_slam_ticks_100px", crusher.slam_ticks)
	await step_until(func() -> bool: return crusher.state == Crusher.State.RETURN, 120)
	await step_until(func() -> bool: return crusher.state == Crusher.State.IDLE, 600)
	check_near(crusher.travel, 0.0, 0.001, "it is home again")
	metric("crusher_return_ticks_100px", crusher.return_ticks)
	check(crusher.return_ticks > crusher.slam_ticks * 4, "the return is much slower than the slam")
	await arena_end()


func test_it_crushes_a_player_under_it() -> void:
	await arena_begin()
	box(Rect2(-100.0, 100.0, 200.0, 20.0))
	add_trap(SCENE, Vector2.ZERO, {})
	player().global_position = ORIGIN + Vector2(0.0, _stand_y(100.0))
	player().velocity = Vector2.ZERO
	var frames := await step_until(func() -> bool: return deaths > 0, 200)
	check(frames > 0, "the slam killed the player under it")
	await arena_end()


func test_it_does_not_kill_from_the_side() -> void:
	await arena_begin()
	box(Rect2(-100.0, 100.0, 200.0, 20.0))
	var crusher := _cycle({"period": 4.0})
	held = ORIGIN + Vector2(24.0, _stand_y(100.0))
	await step(900)
	check(crusher.slam_count >= 3, "it slammed several times (%d)" % crusher.slam_count)
	check(deaths == 0, "a player touching its side lived (%d deaths)" % deaths)
	await arena_end()


func test_it_does_not_kill_a_player_standing_on_top() -> void:
	await arena_begin()
	box(Rect2(-100.0, 140.0, 200.0, 20.0))
	var crusher := _cycle({"period": 4.0, "max_travel": 80.0})
	player().global_position = ORIGIN + Vector2(0.0, -16.0 - 3.0)
	player().velocity = Vector2.ZERO
	await step(60 * 14)
	check(crusher.slam_count >= 3, "it slammed under the player (%d)" % crusher.slam_count)
	check(deaths == 0, "standing on top is safe (%d deaths)" % deaths)
	await arena_end()


func test_it_carries_a_standing_player_up() -> void:
	await arena_begin()
	var crusher := _cycle({"period": 6.0, "max_travel": 80.0, "rest_time": 0.3})
	await step_until(func() -> bool: return crusher.state == Crusher.State.REST, 600)
	await step(10)
	player().global_position = ORIGIN + Vector2(0.0, crusher.travel - 16.0 - 3.0)
	player().velocity = Vector2.ZERO
	await step_until(func() -> bool: return crusher.state == Crusher.State.RETURN, 60)
	await step(30)
	var before := player().global_position.y
	var travel_before := crusher.travel
	await step(60)
	var rose := before - player().global_position.y
	var block_rose := travel_before - crusher.travel
	check(rose > 20.0, "the player rises with the block (%.1f px)" % rose)
	check_near(rose, block_rose, 3.0, "the player keeps up with the block")
	check(deaths == 0, "no deaths while riding")
	await arena_end()


func test_riding_up_into_a_ceiling_squeezes_the_player() -> void:
	await arena_begin()
	box(Rect2(-100.0, -80.0, 200.0, 40.0))
	var crusher := _cycle({"period": 6.0, "max_travel": 60.0, "rest_time": 0.3})
	await step_until(func() -> bool: return crusher.state == Crusher.State.REST, 600)
	await step(10)
	player().global_position = ORIGIN + Vector2(0.0, crusher.travel - 16.0 - 3.0)
	player().velocity = Vector2.ZERO
	var frames := await step_until(func() -> bool: return deaths > 0, 300)
	check(frames > 0, "the player was squeezed against the ceiling")
	await arena_end()


func test_a_rotated_crusher_slams_sideways() -> void:
	await arena_begin()
	box(Rect2(-120.0, -100.0, 20.0, 200.0))
	var crusher := _cycle({"period": 2.0, "max_travel": 200.0}) as Crusher
	crusher.rotation_degrees = 90.0
	_park_player()
	await step_until(func() -> bool: return crusher.state == Crusher.State.REST, 300)
	var x := crusher._body.global_position.x - ORIGIN.x
	check_near(x, -84.0, 1.0, "it stopped against the wall on its left (x %.2f)" % x)
	await arena_end()


func test_a_deactivated_crusher_is_harmless_and_goes_home() -> void:
	await arena_begin()
	box(Rect2(-100.0, 100.0, 200.0, 20.0))
	var crusher := add_trap(SCENE, Vector2.ZERO, {}) as Crusher
	held = ORIGIN + Vector2(0.0, 60.0)
	await step_until(func() -> bool: return crusher.state == Crusher.State.SLAM, 90)
	await step(3)
	crusher.set_active(false)
	await step(2)
	check(crusher.state == Crusher.State.IDLE, "it stopped")
	check_near(crusher.travel, 0.0, 0.001, "it went back to its place")
	held = ORIGIN + Vector2(0.0, _stand_y(100.0))
	await step(180)
	check(deaths == 0, "an inactive crusher never hurt")
	check(crusher.state == Crusher.State.IDLE and crusher.slam_count == 0, "and never moved")
	crusher.set_active(true)
	await step(120)
	check(deaths > 0, "it works again when switched back on")
	await arena_end()


func test_the_cycle_restarts_when_the_player_respawns() -> void:
	await arena_begin()
	box(Rect2(-100.0, 116.0, 200.0, 20.0))
	var crusher := _cycle({"period": 2.0, "max_travel": 120.0})
	_park_player()
	await step_until(func() -> bool: return crusher.slam_started_ticks.size() == 1, 400)
	var first := crusher.slam_started_ticks[0]
	await step(70)
	release_hold()
	player().die()
	await wait_for_respawn()
	check(crusher.state != Crusher.State.SLAM or crusher.tick_count() < 200, "the block did not keep its old phase")
	check(crusher.slam_started_ticks.size() <= 1, "history started over")
	await step_until(func() -> bool: return crusher.slam_started_ticks.size() >= 1, 400)
	check(crusher.slam_started_ticks[0] == first, "the first slam comes at the same tick as before (%d vs %d)" % [crusher.slam_started_ticks[0], first])
	await arena_end()
