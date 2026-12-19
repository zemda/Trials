extends "res://tests/cases/grapple_test.gd"
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=knockback

const PUSH_TICKS := [
	Vector2(76.8, -64.1), Vector2(142.1, -106.5), Vector2(201.1, -143.6), Vector2(253.6, -175.4),
	Vector2(295.0, -201.8), Vector2(295.0, -222.8), Vector2(295.0, -238.5), Vector2(295.0, -248.9),
	Vector2(295.0, -254.0), Vector2(295.0, -253.7), Vector2(295.0, -248.0), Vector2(295.0, -237.0),
	Vector2(290.0, -220.7), Vector2(285.0, -204.3),
]
const KNOCKBACK_ENDS_AT_TICK := 12


func test_a_knockback_pushes_the_same_at_any_frame_rate() -> void:
	await build_arena()
	fill(-40, 12, 40, 14)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 20)
	player().knockback(Vector2(1, -0.3), 100.0, true)
	var ended_at := -1
	for tick in PUSH_TICKS.size():
		await get_tree().physics_frame
		var velocity := player().velocity
		check(velocity.distance_to(PUSH_TICKS[tick]) < 0.1,
				"tick %d: velocity %s, at 60 fps it is %s" % [tick, velocity, PUSH_TICKS[tick]])
		if ended_at < 0 and not player()._is_in_knockback:
			ended_at = tick
	check(ended_at == KNOCKBACK_ENDS_AT_TICK, "the knockback ended on tick %d, at 60 fps on tick %d" % [ended_at, KNOCKBACK_ENDS_AT_TICK])
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))


func test_a_second_knockback_runs_its_full_course_and_a_launch_ends_it() -> void:
	await build_arena()
	fill(-40, 12, 40, 14)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 20)
	player().knockback(Vector2(1, -0.3), 100.0, true)
	await physics_frames(5)
	player().knockback(Vector2(-1, -0.3), 100.0, false)
	await physics_frames(KNOCKBACK_ENDS_AT_TICK - 2)
	check(player()._is_in_knockback, "the first knockback's end cut the second one short")
	await physics_frames(6)
	check(not player()._is_in_knockback, "the second knockback never ended")

	player().knockback(Vector2(1, -0.3), 100.0, false)
	await physics_frames(2)
	player().launch(Vector2(0, -300))
	for tick in 15:
		await get_tree().physics_frame
		check(player()._knockback_velocity == Vector2.ZERO, "tick %d after a launch: the old knockback pushes again (%s)" % [tick, player()._knockback_velocity])
