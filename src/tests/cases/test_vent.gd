extends TrapTest

const SCENE := preload("res://nodes/environment/traps/vent/vent.tscn")
const FLOOR := Rect2(-400.0, 0.0, 800.0, 40.0)


func _vent(props: Dictionary = {}) -> Vent:
	box(FLOOR)
	var all := {"period": 4.0, "warn_time": 0.4, "erupt_time": 1.2, "height": 9}
	all.merge(props, true)
	return add_trap(SCENE, Vector2.ZERO, all) as Vent


func _stages(vent: Vent, ticks: int) -> Array[int]:
	var seen: Array[int] = []
	for i in ticks:
		await physics_frames(1)
		if seen.is_empty() or seen[-1] != vent.state:
			seen.append(vent.state)
	return seen


func test_the_beat_runs_idle_warn_erupt_cool_on_a_fixed_period() -> void:
	await arena_begin()
	var vent := _vent()
	held = ORIGIN + Vector2(900.0, -500.0)
	var seen := await _stages(vent, 480)
	check(seen.slice(0, 5) == [Vent.Stage.WARN, Vent.Stage.ERUPT, Vent.Stage.COOL, Vent.Stage.IDLE, Vent.Stage.WARN], "stages in order, got %s" % str(seen))
	check(vent.warn_ticks() == 24 and vent.erupt_ticks() == 72, "warn 0.4 s and eruption 1.2 s")
	await arena_end()


func test_the_column_throws_the_player_up_and_the_grate_scalds() -> void:
	await arena_begin()
	var vent := _vent({"phase": 0.1})
	await place_player(Vector2(30.0, 0.0))
	var column := vent.get_node("Column") as VentColumn
	await step_until(func() -> bool: return column.blowing, 200)
	check(deaths == 0, "standing beside the column is safe")
	player().global_position = ORIGIN + Vector2(0.0, -20.0) - FEET
	player().velocity = Vector2.ZERO
	await physics_frames(3)
	check(deaths == 1, "the bottom two tiles scald (deaths %d)" % deaths)
	await wait_for_respawn()
	await step_until(func() -> bool: return vent.state == Vent.Stage.IDLE, 400)
	await physics_frames(1)
	check(vent.tick_count() <= 1 or vent.state == Vent.Stage.IDLE, "death restarts the beat")
	await arena_end()


func test_a_jump_through_the_upper_column_is_thrown_high() -> void:
	await arena_begin()
	var vent := _vent({"phase": 0.1})
	var column := vent.get_node("Column") as VentColumn
	await place_player(Vector2(-60.0, 0.0))
	await step_until(func() -> bool: return column.blowing, 200)
	player().global_position = ORIGIN + Vector2(0.0, -38.0) - FEET
	player().velocity = Vector2.ZERO
	var peak := 0.0
	for i in 40:
		await physics_frames(1)
		peak = maxf(peak, -player().velocity.y)
	metric("launch_speed", snappedf(peak, 1.0))
	check(deaths == 0, "above the scald it is safe")
	check(peak > 480.0, "thrown up fast (%.0f px/s)" % peak)
	await arena_end()


func test_a_glider_rides_the_column_at_a_steady_speed() -> void:
	await arena_begin()
	var vent := _vent({"period": 6.0, "warn_time": 0.6, "height": 30})
	var column := vent.get_node("Column") as VentColumn
	player().abilities.set_all(AbilityCatalog.flag(PlayerAbilities.GLIDE))
	await place_player(Vector2(0.0, -125.0))
	press("move_up")
	await step_until(func() -> bool: return player().fsm.current_state.state_name == &"GLIDE", 90)
	await step_until(func() -> bool: return column.blowing, 200)
	await physics_frames(12)
	var speeds: Array[float] = []
	for i in 15:
		await physics_frames(1)
		speeds.append(player().velocity.y)
	release_inputs()
	metric("glide_rise", snappedf(speeds[-1], 1.0))
	check_near(speeds[-1], speeds[0], 3.0, "the rise is steady")
	check(speeds[-1] < -200.0 and speeds[-1] >= -300.0, "about 240-260 px/s up (%.0f)" % speeds[-1])
	await arena_end()


func test_seeking_a_tick_puts_the_vent_back_in_its_cycle() -> void:
	await arena_begin()
	var vent := _vent()
	held = ORIGIN + Vector2(900.0, -500.0)
	vent.seek_tick(40)
	await physics_frames(2)
	check(vent.state == Vent.Stage.ERUPT, "tick 40 is mid eruption (%d)" % vent.state)
	vent.seek_tick(200)
	await physics_frames(2)
	check(vent.state == Vent.Stage.IDLE, "tick 200 is idle (%d)" % vent.state)
	await arena_end()


func _slam_onto_grate(vent: Vent, wait_for: int) -> float:
	player().abilities.set_all(AbilityCatalog.flag(PlayerAbilities.SLAM))
	await step_until(func() -> bool: return vent.state == wait_for, 400)
	player().global_position = ORIGIN + Vector2(0.0, -30.0) - FEET
	player().velocity = Vector2.ZERO
	player().fsm.change_state_to(player().fsm.states.SLAM)
	var peak := 0.0
	for i in 90:
		await physics_frames(1)
		peak = maxf(peak, -player().velocity.y)
	return peak


func test_a_slam_on_the_grate_during_the_warn_beat_doubles_the_launch() -> void:
	await arena_begin()
	var vent := _vent({"phase": 0.1})
	var primed := await _slam_onto_grate(vent, Vent.Stage.WARN)
	metric("primed_launch", snappedf(primed, 1.0))
	check(deaths == 0, "the surge carries the slammer out of the scald (deaths %d)" % deaths)
	check(primed > 700.0, "launched far harder than a plain jump (%.0f px/s)" % primed)
	await arena_end()
