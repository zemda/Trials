extends "res://tests/cases/grapple_test.gd"
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=test_grapple_lifecycle

## Distance and angle from the hand to a ceiling hook point, and the tick on which the player starts grappling at 60 fps; -1 is a miss.
const HOOK_TICKS := [
	[30.0, 30.0, 2], [55.0, 0.0, 4], [55.0, 30.0, 3], [70.0, 30.0, 5], [133.0, 0.0, 9],
	[333.0, 0.0, 24], [470.0, 30.0, 35], [495.0, 0.0, 37], [495.0, 30.0, 36], [512.0, 30.0, -1],
]


func test_the_hook_lands_on_the_same_tick_at_any_frame_rate() -> void:
	await build_arena()
	fill(-80, 12, 80, 14)
	await physics_frames(3)
	var feet := ARENA_ORIGIN + Vector2(0, 189)
	var hand := feet + Vector2(0, -13)
	for case in HOOK_TICKS:
		var direction := Vector2.UP.rotated(deg_to_rad(case[1]))
		var point := add_hook_point(hand + direction * case[0] + Vector2(-16, 0), 0.0)
		await physics_frames(3)
		await reset_player(feet, 20)
		shoot_at(hand + direction * (case[0] + 2.5))
		var grappling_at := -1
		for tick in 60:
			await get_tree().physics_frame
			if player().fsm.current_state.state_name == &"GRAPPLING":
				grappling_at = tick
				break
		check(grappling_at == case[2], "%d px at %d degrees: grappling from tick %d, at 60 fps it is %d" % [case[0], case[1], grappling_at, case[2]])
		point.queue_free()
		await physics_frames(2)
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))


func test_a_one_time_hook_point_breaks_only_after_release() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)
	fill(2, 3, 5, 3)
	var point := add_hook_point(ARENA_ORIGIN + Vector2(48, 64), 0.0, 1.0)
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(0, 189), 10)
	shoot_at(ARENA_ORIGIN + Vector2(64, 66.5))
	await physics_frames(90)
	check(hook.is_hooked() and is_instance_valid(point) and not point.is_queued_for_deletion(),
			"the one-time hook point broke while the player hung on it")
	release("grapple")
	await physics_frames(5)
	check(not is_instance_valid(point) or point.is_queued_for_deletion(), "the one-time hook point did not break after release")
