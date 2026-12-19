extends "res://tests/hook_toy_test.gd"
##   tools/godot.sh --headless --fixed-fps 144 res://tests/test_runner.tscn -- --filter=test_rail_hook

const RAIL_Y := 40.0
const FEET_Y := 189.0
const SPAN := 240.0
const SPEED := 120.0
## Recorded at 60 fps: hook tick; carriage and hand offset 30 and 60 ticks after the bite; launch velocity; flight in 30 ticks; carriage 100 ticks later.
const PINNED_RIDE := [9, Vector2(46.5, 0.0), Vector2(-12.47461, 70.85059), Vector2(146.1001, 0.0), Vector2(0.67041, 46.06641),
		Vector2(201.5642, 0.0), Vector2(66.36523, 89.85742), Vector2(82.6665, 0.0)]
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const COST_COUNT := 10
const COST_TICKS := 120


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


func _carriage_velocity(rail: RailHook, tick: int) -> Vector2:
	return (rail.point_at(rail.distance_at(tick)) - rail.point_at(rail.distance_at(tick - 1))) * Engine.physics_ticks_per_second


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


func test_letting_go_keeps_the_speed_of_the_point() -> void:
	await _arena()
	var rail := _open_rail()
	await physics_frames(3)
	var cycle := roundi(rail.cycle_seconds() * Engine.physics_ticks_per_second)
	var launches := []
	for fraction in [0.0, 0.25, 0.5, 0.75]:
		rail.reset()
		await _stand_under(rail, 20.0)
		if not check(await _hook_on(rail) >= 0, "the shot did not catch the strap for a release at %.2f" % fraction):
			continue
		var release_tick := cycle + roundi(fraction * cycle)
		while rail.tick() < release_tick - 1:
			await get_tree().physics_frame
		release("grapple")
		var expected := _carriage_velocity(rail, release_tick)
		await get_tree().physics_frame
		var got := player().velocity
		launches.append([fraction, expected.x, got.x])
		check(got.distance_to(expected) < 4.0, "let go at %.2f of the cycle: launched at %s, the carriage moved at %s" % [fraction, got, expected])
	metric("launches_cycle_expected_got", str(launches))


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


func test_death_returns_a_switch_driven_rail_to_what_the_checkpoint_had() -> void:
	await _arena()
	var target: SwitchTarget = TARGET.instantiate()
	target.channel = "r"
	level.add_child(target)
	target.global_position = ARENA_ORIGIN + Vector2(0.0, -100.0)
	var rail := _open_rail({"channel": "r"})
	await physics_frames(3)
	check(not rail.active, "set up: the rail runs with its switch off")
	target.hit(&"hook")
	await physics_frames(3)
	check(rail.active, "set up: the switch did not start the rail")
	player().die()
	check(not rail.active, "the rail kept running after a death put its switch back")


func test_a_hazard_death_while_riding_leaves_no_solid_carriage_behind() -> void:
	await _arena()
	var rail := _open_rail()
	await physics_frames(3)
	await _stand_under(rail, 20.0)
	check(await _hook_on(rail) >= 0, "set up: the strap was caught")
	await physics_frames(30)
	var underside: CollisionShape2D = rail.get_node("Carriage/Shape")
	check(not underside.disabled, "set up: the underside holds the rider")
	var hazard := Area2D.new()
	hazard.collision_layer = 4
	hazard.collision_mask = 0
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	box.shape.size = Vector2(48.0, 48.0)
	hazard.add_child(box)
	level.add_child(hazard)
	hazard.global_position = player().global_position + Vector2(0.0, -12.0)
	await wait_until_alive()
	hazard.queue_free()
	await physics_frames(2)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = underside.shape
	query.transform = underside.global_transform
	query.collision_mask = rail.get_node("Carriage").collision_layer
	var hits := player().get_world_2d().direct_space_state.intersect_shape(query)
	check(hits.filter(func(hit: Dictionary) -> bool: return hit.collider == rail.get_node("Carriage")).is_empty(),
			"after the respawn the carriage still blocks like a ridden one")


func wait_until_alive() -> void:
	for tick in 120:
		await get_tree().physics_frame
		if not player().is_dead:
			return


func test_the_hook_catches_a_carriage_at_full_reach() -> void:
	await _arena()
	var reach: float = hook.get_node("Aim").get_reach()
	var hand := ARENA_ORIGIN + Vector2(0, FEET_Y - 13.0)
	var up := Vector2(0.35, -1.0).normalized()
	for case in [[-4.0, true, false], [8.0, false, false], [-15.0, true, true]]:
		var rail := _open_rail({"active": case[2]})
		await physics_frames(1)
		var bite_offset := strap_bite(rail) - rail.global_position
		rail.global_position = hand + up * (reach + float(case[0])) - bite_offset
		rail.reset()
		await physics_frames(2)
		await reset_player(hand + Vector2(0, 13), 2)
		var from_bite := strap_bite(rail).distance_to(hook.global_position)
		if case[2]:
			for i in 4:
				var meet := lead_aim(rail, hook.global_position)
				rail.global_position += up * (reach + float(case[0]) - meet.distance_to(hook.global_position))
			from_bite = lead_aim(rail, hook.global_position).distance_to(hook.global_position)
		var tick := await _hook_on(rail)
		check((tick >= 0) == case[1], "%s carriage %.1f px from the hand (reach %.1f): caught %s"
				% ["moving" if case[2] else "standing", from_bite, reach, tick >= 0])
		await reset_player(hand + Vector2(0, 13), 1)
		rail.queue_free()
		await physics_frames(2)


func test_ride_mode_waits_runs_and_rolls_back() -> void:
	await _arena()
	var rail := _open_rail({"mode": RailHook.Mode.RIDE, "speed": 160.0, "return_speed": 80.0})
	await physics_frames(3)
	var home := rail.carriage_position()
	await physics_frames(60)
	check(rail.carriage_position() == home, "a ride rail moved without a rider")
	await _stand_under(rail, -20.0)
	check(await _hook_on(rail) >= 0, "set up: the strap was caught")
	var top := 0.0
	for tick in 150:
		await get_tree().physics_frame
		top = maxf(top, absf(hook.carry_velocity().x))
	check(rail.carriage_position().distance_to(home + Vector2(SPAN, 0)) < 0.01, "the ride did not reach the end of the rail")
	check(absf(top - 160.0) < 0.5, "the ride topped out at %.1f px/s, not its speed" % top)
	check(hand_offset(rail).distance_to(Vector2(rail.hook_point().get_node("CollisionShape2D").global_position.x - rail.carriage_position().x, 46.07)) < 2.0,
			"the rider is not hanging under the carriage at the end (%s)" % hand_offset(rail))
	release("grapple")
	await physics_frames(2)
	var away := rail.carriage_position().x
	await physics_frames(int(SPAN / 80.0 * 60.0) + 90)
	check(away > home.x + SPAN - 2.0 and rail.carriage_position() == home, "the carriage did not roll back home after the rider let go")


func test_a_switched_off_rail_stands_still_until_switched_on() -> void:
	await _arena()
	var rail := _open_rail({"active": false})
	await physics_frames(3)
	var home := rail.carriage_position()
	await physics_frames(40)
	check(rail.carriage_position() == home, "an inactive rail moved")
	rail.set_active(true)
	await physics_frames(40)
	check(rail.carriage_position().x > home.x + 5.0, "the rail did not start when switched on")


func test_a_ride_past_a_wall_keeps_the_rope_out_of_tiles() -> void:
	await _arena()
	fill(6, 6, 7, 11)
	var rail := add_rail_hook(ARENA_ORIGIN + Vector2(-80, RAIL_Y), PackedVector2Array([Vector2.ZERO, Vector2(320, 0)]),
			{"mode": RailHook.Mode.RIDE, "speed": 140.0})
	await physics_frames(3)
	await reset_player(ARENA_ORIGIN + Vector2(-150, FEET_Y), 10)
	var tick := await _hook_on(rail)
	if not check(tick >= 0, "set up: the strap was caught"):
		return
	var wrapped := 0
	var through := 0
	for i in 180:
		await get_tree().physics_frame
		if not hook.is_hooked():
			break
		wrapped = maxi(wrapped, hook.get_bend_count())
		var points: PackedVector2Array = hook.get_rope_points()
		for p in range(points.size() - 1):
			var length := points[p].distance_to(points[p + 1])
			for s in maxi(int(length / 2.0), 1) + 1:
				var spot := points[p].lerp(points[p + 1], float(s) / maxi(int(length / 2.0), 1))
				if _deep_in_solid(spot):
					through += 1
	metric("bends_seen", wrapped)
	check(through == 0, "the rope passed through tiles on %d samples" % through)


func _deep_in_solid(point: Vector2) -> bool:
	for offset in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
		if layer.get_cell_source_id(layer.local_to_map(layer.to_local(point + offset))) == -1:
			return false
	return true


## Compares, on every drawn frame, where the hook head is drawn with where the strap is drawn.
class HeadWatch extends Node:
	var rail: RailHook
	var hook: Node2D
	var line: HookLine
	var offset := Vector2.ZERO
	var before := Vector2.ZERO
	var now := Vector2.ZERO
	var gaps: Array[Vector2] = []

	func _ready() -> void:
		process_priority = 1000
		process_physics_priority = 1000
		now = rail.carriage_position()
		before = now

	func _physics_process(_delta: float) -> void:
		before = now
		now = rail.carriage_position()

	func _process(_delta: float) -> void:
		if not hook.is_hooked():
			return
		var strap := before.lerp(now, Engine.get_physics_interpolation_fraction()) + offset
		gaps.append(line.global_position - line._shift + line._head_tip - strap)


func test_the_rope_head_stays_on_the_strap_between_ticks() -> void:
	GameOptions.set_smooth_motion_enabled(true)
	await _arena()
	var rail := _open_rail({"mode": RailHook.Mode.RIDE, "speed": 200.0})
	await physics_frames(3)
	await _stand_under(rail, 0.0)
	check(await _hook_on(rail) >= 0, "set up: the strap was caught")
	await physics_frames(20)
	var watch := HeadWatch.new()
	watch.rail = rail
	watch.hook = hook
	watch.line = hook.get_node("HookLine")
	watch.offset = anchor_offset(rail) + hook.bite_offset()
	add_child(watch)
	await physics_frames(70)
	var gaps := watch.gaps
	watch.queue_free()
	var spread := 0.0
	for gap in gaps:
		spread = maxf(spread, gap.distance_to(gaps[0]))
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))
	metric("frames_compared", gaps.size())
	metric("head_to_strap_wobble_px", snappedf(spread, 0.001))
	check(gaps.size() > 60, "too few frames compared (%d)" % gaps.size())
	check(spread < 0.05, "the hook head wobbles %.3f px against the strap between ticks" % spread)


func test_the_ride_is_the_same_at_any_frame_rate() -> void:
	await _arena()
	var rail := _open_rail({"mode": RailHook.Mode.RIDE, "speed": 200.0, "return_speed": 80.0})
	await physics_frames(3)
	await _stand_under(rail, -30.0)
	var got: Array = [await _hook_on(rail)]
	for i in 61:
		if i == 30 or i == 60:
			got.append(rail.carriage_position() - rail.global_position)
			got.append(hand_offset(rail))
		if i < 60:
			await get_tree().physics_frame
	release("grapple")
	await get_tree().physics_frame
	got.append(player().velocity)
	var from := player().global_position
	await physics_frames(30)
	got.append(player().global_position - from)
	await physics_frames(100)
	got.append(rail.carriage_position() - rail.global_position)
	var report := []
	for value in got:
		report.append(str(value))
	metric("ride", ", ".join(report))
	metric("process_frames_per_second", roundi(1.0 / get_process_delta_time()))
	if not check(got.size() == PINNED_RIDE.size(), "recorded %d values, pinned %d" % [got.size(), PINNED_RIDE.size()]):
		return
	check(got[0] == PINNED_RIDE[0], "hooked on tick %d, at 60 fps it was %d" % [got[0], PINNED_RIDE[0]])
	for i in range(1, got.size()):
		check(got[i].distance_to(PINNED_RIDE[i]) < 0.01, "value %d is %s, at 60 fps it was %s" % [i, got[i], PINNED_RIDE[i]])


func test_ten_rails_cost_little() -> void:
	await _arena()
	var rails: Array[RailHook] = []
	for i in COST_COUNT:
		rails.append(add_rail_hook(ARENA_ORIGIN + Vector2(-300 + (i % 5) * 130, 20 + floori(i / 5.0) * 70),
				PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(100, 30)]), {"speed": 150.0}))
	await physics_frames(10)
	var started := Time.get_ticks_usec()
	for tick in COST_TICKS:
		for rail in rails:
			rail._physics_process(1.0 / 60.0)
	var script_usec := float(Time.get_ticks_usec() - started) / COST_TICKS
	var physics := 0.0
	for tick in COST_TICKS:
		await get_tree().physics_frame
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	for rail in rails:
		rail.set_active(false)
	var idle := 0.0
	for tick in COST_TICKS:
		await get_tree().physics_frame
		idle += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var moving_usec := (physics - idle) / COST_TICKS * 1.0e6
	metric("ten_rails_script_usec_per_tick", snappedf(script_usec, 0.1))
	metric("ten_rails_frame_usec_per_tick_over_idle", snappedf(moving_usec, 0.1))
	check(script_usec < 500.0, "ten rails cost %.1f us a tick in script" % script_usec)
