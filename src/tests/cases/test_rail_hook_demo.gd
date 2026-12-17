extends "res://tests/hook_toy_test.gd"
## Each room of the rail hook demo played with the hook and the movement keys.

const DEMO := "res://tests/fixtures/rail_hook_demo.tscn"
const T := 16.0
const FLOOR := 14 * T
const FEET := 3.0
const SPIKE_REACH := 36.0

var deaths := 0
var lowest_over_spikes := INF


func _count_death() -> void:
	deaths += 1


func _demo() -> void:
	await use_level(DEMO)
	deaths = 0
	lowest_over_spikes = INF
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await physics_frames(20)


func _rails() -> Array[RailHook]:
	var found: Array[RailHook] = []
	for node in level.get_node("HookPoints").get_children():
		if node is RailHook:
			found.append(node)
	found.sort_custom(func(a: RailHook, b: RailHook) -> bool: return a.global_position.x < b.global_position.x)
	return found


func _wait_for(done: Callable, seconds: float) -> int:
	for tick in roundi(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		_watch_spikes()
		if done.call():
			return tick
	return -1


func _watch_spikes() -> void:
	var x := player().global_position.x
	if (x > 12 * T and x < 28 * T) or (x > 80 * T and x < 96 * T):
		lowest_over_spikes = minf(lowest_over_spikes, FLOOR - (player().global_position.y + FEET))


func _walk_to(x: float) -> void:
	var action := &"move_right" if x > player().global_position.x else &"move_left"
	var right := action == &"move_right"
	await between_ticks()
	press(action)
	await _wait_for(func() -> bool: return (player().global_position.x >= x) == right, 6.0)
	release(action)
	await _wait_for(func() -> bool: return player().is_on_floor() and absf(player().velocity.x) < 1.0, 1.0)


func _teleport(x: float, floor_y: float) -> void:
	await reset_player(Vector2(x, floor_y - FEET), 10)


func _on_floor_at(feet_y: float) -> bool:
	return player().is_on_floor() and absf(player().global_position.y + FEET - feet_y) < 1.5


## Catches a CYCLE carriage as it leaves the left end, rides it to the right end and lets go there.
func _ride_across(rail: RailHook) -> bool:
	var leaving := func() -> bool:
		return rail.distance_at(rail._tick) < 24.0 and rail.distance_at(rail._tick + 1) > rail.distance_at(rail._tick)
	if not check(await _wait_for(leaving, rail.cycle_seconds() + 1.0) >= 0, "the carriage never came back to the left end"):
		return false
	shoot_at(lead_aim(rail, hook.global_position))
	if not check(await hooked_tick(60) >= 0, "the shot missed the carriage at the left end"):
		return false
	var at_end := func() -> bool: return rail.distance_at(rail._tick) >= rail.route_length() - 1.0
	check(await _wait_for(at_end, rail.cycle_seconds()) >= 0, "the carriage did not reach the right end")
	check(hook.is_hooked(), "the hook let go during the ride")
	check(hand_offset(rail).y > 40.0, "the rider is not hanging under the carriage (hand at %s from it)" % hand_offset(rail))
	release(&"grapple")
	return await _wait_for(func() -> bool: return player().is_on_floor(), 2.0) >= 0


func _walk_into_the_exit() -> bool:
	await between_ticks()
	press(&"move_right")
	var done := await _wait_for(func() -> bool: return level._is_completed, 4.0) >= 0
	await release_inputs()
	return done


func _report(room: String) -> String:
	return "%s: player at (%.1f, %.1f) floor %s deaths %d" % [room, player().global_position.x,
			player().global_position.y + FEET, player().is_on_floor(), deaths]


func test_room_a_ride_over_the_spikes() -> void:
	await _demo()
	var rail := _rails()[0]
	await _walk_to(8 * T)
	check(_on_floor_at(FLOOR) and player().global_position.x < 12 * T, _report("waiting at the pit edge"))
	await _ride_across(rail)
	metric("lowest_feet_over_spikes_px", snappedf(lowest_over_spikes, 0.1))
	check(_on_floor_at(FLOOR) and player().global_position.x > 28 * T, _report("let go above the far floor"))
	check(lowest_over_spikes > SPIKE_REACH, "the rider's feet came within %.1f px of the spike floor" % lowest_over_spikes)
	await _walk_to(36 * T)
	check(_on_floor_at(FLOOR), _report("at the checkpoint of room B"))
	check(deaths == 0, "no deaths (%d)" % deaths)


func test_room_b_the_lift_waits_runs_and_rolls_back() -> void:
	await _demo()
	var rail := _rails()[1]
	await _teleport(35 * T + 8.0, FLOOR)
	await _walk_to(42 * T)
	await physics_frames(30)
	check(rail.carriage_position() == rail.global_position, "the lift waits at its first corner")
	shoot_at(strap_bite(rail))
	if not check(await hooked_tick(60) >= 0, "the shot missed the waiting carriage"):
		return
	var top := func() -> bool: return rail._distance >= rail.route_length() and rail._ride_speed == 0.0
	check(await _wait_for(top, 6.0) >= 0, "the lift did not run to its last corner while ridden")
	await physics_frames(30)
	release(&"grapple")
	check(await _wait_for(func() -> bool: return _on_floor_at(8 * T), 2.0) >= 0, _report("dropped onto the cliff top"))
	check(player().global_position.x > 52 * T + 8.0, _report("landed past the cliff edge"))
	check(await _wait_for(func() -> bool: return rail._distance == 0.0, 8.0) >= 0, "the empty lift rolled back to the start")
	await _walk_to(70 * T)
	check(_on_floor_at(FLOOR), _report("down at the checkpoint of room C"))
	check(deaths == 0, "no deaths (%d)" % deaths)


func test_room_c_the_target_starts_the_rail() -> void:
	await _demo()
	var rail := _rails()[2]
	var target: SwitchTarget = level.get_node("Switches").get_children().filter(func(n: Node) -> bool: return n is SwitchTarget)[0]
	await _teleport(70 * T + 8.0, FLOOR)
	await _walk_to(73 * T + 12.0)
	var parked := rail.carriage_position()
	await physics_frames(60)
	check(not rail.active and rail.carriage_position() == parked, "the rail stands still before the target is hit")
	shoot_at(target.global_position)
	check(await _wait_for(func() -> bool: return target.is_on(), 1.0) >= 0, "the hook did not hit the target")
	release(&"grapple")
	check(await _wait_for(func() -> bool: return rail.active, 0.2) >= 0, "the target did not start the rail")
	await physics_frames(4)
	await _ride_across(rail)
	metric("lowest_feet_over_spikes_px", snappedf(lowest_over_spikes, 0.1))
	check(_on_floor_at(FLOOR) and player().global_position.x > 96 * T, _report("let go above the far floor"))
	check(lowest_over_spikes > SPIKE_REACH, "the rider's feet came within %.1f px of the spike floor" % lowest_over_spikes)
	check(deaths == 0, "no deaths (%d)" % deaths)
	check(await _walk_into_the_exit(), _report("walked into the exit and finished the level"))
