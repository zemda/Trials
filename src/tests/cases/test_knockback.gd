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
