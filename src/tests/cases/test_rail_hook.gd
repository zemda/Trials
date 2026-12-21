extends "res://tests/hook_toy_test.gd"
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=test_rail_hook

const RAIL_Y := 40.0
const FEET_Y := 189.0
const SPAN := 240.0
const SPEED := 120.0


func _arena() -> void:
	await build_arena()
	fill(-40, 12, 60, 14)


func _open_rail(settings := {}) -> RailHook:
	var all := {"speed": SPEED}
	all.merge(settings, true)
	return add_rail_hook(ARENA_ORIGIN + Vector2(0, RAIL_Y), PackedVector2Array([Vector2.ZERO, Vector2(SPAN, 0)]), all)


func _stand_under(rail: RailHook, x := 0.0) -> void:
	await reset_player(Vector2(rail.carriage_position().x + x, ARENA_ORIGIN.y + FEET_Y), 10)


func _hook_on(rail: RailHook) -> int:
	shoot_at(lead_aim(rail, hook.global_position) if rail.mode == RailHook.Mode.CYCLE and rail.active else strap_bite(rail))
	return await hooked_tick(60)


func test_riding_keeps_the_rope_on_the_strap_for_several_cycles() -> void:
	await _arena()
	var rail := _open_rail()
	await physics_frames(3)
	await _stand_under(rail, 20.0)
	if not check(await _hook_on(rail) >= 0, "the shot did not catch the moving strap"):
		return
	var bite := anchor_offset(rail)
	var cycle := roundi(rail.cycle_seconds() * Engine.physics_ticks_per_second)
	var worst_anchor := 0.0
	var worst_end := 0.0
	var bends := 0
	var hands: Array[Vector2] = []
	var settle := 0.0
	for tick in 60 + cycle * 4:
		await get_tree().physics_frame
		worst_anchor = maxf(worst_anchor, anchor_offset(rail).distance_to(bite))
		var points: PackedVector2Array = hook.get_rope_points()
		worst_end = maxf(worst_end, points[-1].distance_to(grip().global_position + hook.bite_offset()))
		bends = maxi(bends, hook.get_bend_count())
		if tick >= 60:
			hands.append(hand_offset(rail))
	for i in cycle:
		settle = maxf(settle, hands[i].distance_to(hands[i + cycle]))
	hands = hands.slice(cycle)
	var drift := 0.0
	var spread := 0.0
	for i in hands.size():
		spread = maxf(spread, hands[i].distance_to(hands[0]))
		if i >= cycle:
			drift = maxf(drift, hands[i].distance_to(hands[i - cycle]))
	metric("anchor_off_strap_px", snappedf(worst_anchor, 0.0001))
	metric("rope_end_off_anchor_px", snappedf(worst_end, 0.0001))
	metric("hand_settle_in_first_cycle_px", snappedf(settle, 0.001))
	metric("hand_drift_per_cycle_px", snappedf(drift, 0.0001))
	metric("hand_spread_px", snappedf(spread, 0.001))
	check(hook.is_hooked(), "the hook let go during the ride")
	check(worst_anchor < 0.001, "the anchor left the strap by %.4f px" % worst_anchor)
	check(worst_end < 0.001, "the rope end left the anchor by %.4f px" % worst_end)
	check(bends == 0, "the rope wrapped in open air (%d bends)" % bends)
	check(settle < 1.0, "the rider takes more than a cycle to settle (%.3f px)" % settle)
	check(drift < 0.01, "the hand drifts %.4f px from one cycle to the next" % drift)
	check(spread < 1.0, "the rider swings %.3f px under the carriage" % spread)


func test_death_while_riding_restarts_the_rail() -> void:
	await _arena()
	var rail := _open_rail()
	await physics_frames(3)
	await _stand_under(rail, 20.0)
	check(await _hook_on(rail) >= 0, "set up: the strap was caught")
	var start := rail.global_position + rail.point_at(rail.distance_at(0))
	await physics_frames(50)
	var first_run: Array[Vector2] = []
	player().die()
	check(not hook.is_hooked(), "the hook stayed on after death")
	check(rail.tick() == 0 and rail.carriage_position() == start, "the rail did not restart on death (tick %d)" % rail.tick())
	check(not rail.is_ridden(), "the rail still counts a rider after death")
	await wait_until_alive()
	for tick in 90:
		await get_tree().physics_frame
		first_run.append(rail.carriage_position())
	player().die()
	await wait_until_alive()
	var worst := 0.0
	for tick in 90:
		await get_tree().physics_frame
		worst = maxf(worst, rail.carriage_position().distance_to(first_run[tick]))
	check(worst < 0.001, "a retry is not the same: the carriage is %.4f px off the last retry" % worst)
	check(is_instance_valid(rail.hook_point()) and not rail.hook_point().is_queued_for_deletion(), "the respawn freed the strap")
	check(rail.hook_point().get_parent() == rail.get_node("Carriage"), "the strap left the carriage")
	await _stand_under(rail, 0.0)
	check(await _hook_on(rail) >= 0, "the strap cannot be caught after a respawn")


func wait_until_alive() -> void:
	for tick in 120:
		await get_tree().physics_frame
		if not player().is_dead:
			return
