extends "res://tests/hook_toy_test.gd"

const FLOOR := 192.0
const FEET := 189.0


func _arena() -> void:
	await build_arena()
	fill(-60, 12, 60, 14)


func _floor_y() -> float:
	return ARENA_ORIGIN.y + FLOOR


func _stand(x: float) -> void:
	await reset_player(Vector2(ARENA_ORIGIN.x + x, ARENA_ORIGIN.y + FEET), 12)


func _pull(crate: HookCrate, aim := Vector2.INF) -> int:
	shoot_at(crate.global_position if aim == Vector2.INF else aim)
	return await hooked_tick(60)


func test_from_the_ground_the_hook_reels_the_crate_in() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 220, _floor_y())
	await physics_frames(3)
	await _stand(0)
	var start := player().global_position
	if not check(await _pull(crate) >= 0, "the shot did not catch the crate"):
		return
	check(hook.is_pulling(), "a hook shot from the ground does not pull")
	var moved := 0.0
	var top := 0.0
	for tick in 150:
		await get_tree().physics_frame
		moved = maxf(moved, player().global_position.distance_to(start))
		top = maxf(top, absf(crate.velocity.x))
	var gap := crate.global_position.x - HookCrate.HALF - (player().global_position.x + HookCrate.PLAYER_HALF)
	metric("player_moved_px", snappedf(moved, 0.01))
	metric("crate_top_speed", snappedf(top, 0.1))
	metric("gap_to_player_px", snappedf(gap, 0.01))
	check(moved < 2.0, "the player was dragged %.2f px while pulling from the ground" % moved)
	check(player().is_on_floor(), "the player left the floor while pulling")
	check(absf(top - crate.pull_speed) < 1.0, "the crate topped out at %.1f px/s, not its pull speed" % top)
	check(absf(gap - crate.stop_gap) < 3.0, "the crate stopped %.2f px from the player, not about %.1f" % [gap, crate.stop_gap])
	check(crate.is_on_floor() and absf(crate.velocity.x) < 1.0, "the crate is still sliding next to the player")
	check(hook.is_hooked(), "the hook let go while the button is held")
	release("grapple")
	await physics_frames(5)
	check(not hook.is_hooked() and not crate.is_pulled(), "the crate is still pulled after letting go")


func test_death_sends_the_crate_home() -> void:
	await _arena()
	var crate := add_crate(ARENA_ORIGIN.x + 220, _floor_y())
	await physics_frames(10)
	var home := crate.home
	await _stand(0)
	check(await _pull(crate) >= 0, "set up: the crate was caught")
	await physics_frames(30)
	check(crate.global_position.distance_to(home) > 20.0, "set up: the crate moved")
	player().die()
	check(crate.global_position == home and crate.velocity == Vector2.ZERO, "the crate did not go home on death")
	check(not crate.is_pulled() and not hook.is_hooked(), "the crate is still pulled after death")
	await _alive()
	await physics_frames(20)
	check(crate.global_position.distance_to(home) < 0.2, "the crate did not stay home after the respawn")
	await _stand(0)
	check(await _pull(crate) >= 0, "the crate cannot be caught after a respawn")


func _alive() -> void:
	for tick in 300:
		await get_tree().physics_frame
		if not player().is_dead and player().is_physics_processing() and GameManager.is_player_input_enabled():
			break
	await physics_frames(5)
