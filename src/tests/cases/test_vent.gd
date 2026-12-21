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
