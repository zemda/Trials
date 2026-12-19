extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const LEDGE := Vector2(0.0, -7000.0)


func _ledge(level: Node) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(400.0, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = LEDGE + Vector2(0.0, 16.0)


func _tide(level: Node, origin_y: float, props: Dictionary = {}) -> Tide:
	var tide: Tide = load("res://nodes/environment/hazards/tide/Tide.tscn").instantiate()
	for key in props:
		tide.set(key, props[key])
	tide.position = Vector2(0.0, origin_y)
	level.add_child(tide)
	await physics_frames(2)
	return tide


func _to_ledge() -> void:
	player().global_position = LEDGE
	player().velocity = Vector2.ZERO
	await physics_frames(20)


func _count_deaths() -> Array:
	var deaths := [0]
	player().player_death.connect(func() -> void: deaths[0] += 1)
	return deaths


func _frames_until_death(deaths: Array, limit: int) -> int:
	var before: int = deaths[0]
	for tick in limit:
		await get_tree().physics_frame
		if deaths[0] > before:
			return tick + 1
	return -1


func _wait_alive() -> void:
	for tick in 200:
		await get_tree().physics_frame
		if not player().is_dead and not get_tree().current_scene._is_recreating_nodes:
			break


func test_it_waits_for_the_start_line_then_rises_at_speed_and_stops() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	var origin := LEDGE.y + 400.0
	var tide := await _tide(level, origin, {"start_height": LEDGE.y + 50.0, "speed": 120.0, "stop_height": origin - 300.0})
	await physics_frames(60)
	check(not tide.is_running(), "the tide is idle below the start line")
	check(not tide.visible, "the tide is hidden before it starts")
	check_near(tide.surface_y(), origin, 0.0001, "the surface does not move before the start line")

	var started := [0]
	tide.started.connect(func() -> void: started[0] += 1)
	await _to_ledge()
	check(started[0] == 1, "crossing the start line starts the tide once (%d)" % started[0])
	check(tide.visible, "the tide is visible once started")

	var ticks := 30
	var from := tide.surface_y()
	await physics_frames(ticks)
	var rose := from - tide.surface_y()
	var expected := 120.0 * ticks / Engine.physics_ticks_per_second
	metric("tide_rise_px_over_%d_ticks" % ticks, rose)
	check_near(rose, expected, 0.01, "the surface rises exactly speed * time")

	await physics_frames(120)
	check_near(tide.surface_y(), origin - 300.0, 0.0001, "the surface stops at stop_height")
	await physics_frames(60)
	check_near(tide.surface_y(), origin - 300.0, 0.0001, "and stays there")


func test_it_kills_exactly_when_the_surface_reaches_the_feet() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	await _to_ledge()
	var feet := player().global_position.y
	var deaths := _count_deaths()

	var safe := await _tide(level, feet + 200.0, {"start_on_ready": true, "speed": 300.0, "stop_height": feet + 1.0})
	await physics_frames(120)
	check_near(safe.surface_y(), feet + 1.0, 0.0001, "the surface rests 1 px below the feet")
	check(deaths[0] == 0, "no death with the surface 1 px below the feet")
	safe.queue_free()
	await physics_frames(2)

	var lethal := await _tide(level, feet + 200.0, {"start_on_ready": true, "speed": 300.0, "stop_height": feet})
	var ticks := await _frames_until_death(deaths, 120)
	metric("tide_kill_ticks", ticks)
	check(ticks > 0, "the surface reaching the feet kills")
	await physics_frames(30)
	check(deaths[0] == 1, "exactly one death (%d)" % deaths[0])
	lethal.queue_free()


func _die_and_respawn(_level: Node, _tide_node: Tide) -> void:
	player().die()
	await _wait_alive()
	await physics_frames(1)


func test_after_a_death_it_drops_to_the_gap_waits_and_rises() -> void:
	var level: Node = await load_level(LEVEL)
	var start: Vector2 = level.get_node("PlayerStartPoint").global_position
	var tide := await _tide(level, start.y + 800.0, {"start_on_ready": true, "speed": 120.0, "restart_delay": 1.0, "reset_gap": 300.0})
	await physics_frames(30)
	await _die_and_respawn(level, tide)
	var feet := player().global_position.y
	check_near(tide.surface_y() - feet, 300.0, 4.0, "the surface sits reset_gap below the respawn")
	var peak := tide.surface_y()
	var ticks := 0
	for tick in 300:
		await get_tree().physics_frame
		ticks += 1
		if tide.surface_y() < peak - 0.01:
			break
		peak = maxf(peak, tide.surface_y())
	var seconds := float(ticks) / Engine.physics_ticks_per_second
	metric("tide_restart_delay_s", seconds)
	check_near(seconds, 1.0, 0.1, "the tide waits restart_delay before rising")


func test_a_respawn_above_the_stop_line_brings_the_water_back_only_to_it() -> void:
	var level: Node = await load_level(LEVEL)
	var start: Vector2 = level.get_node("PlayerStartPoint").global_position
	var tide := await _tide(level, start.y + 800.0, {"start_on_ready": true, "reset_gap": 300.0, "stop_height": start.y + 400.0})
	await physics_frames(30)
	await _die_and_respawn(level, tide)
	var highest := tide.surface_y()
	for tick in 120:
		await get_tree().physics_frame
		highest = minf(highest, tide.surface_y())
	check(highest >= tide.stop_height - 0.01, "the water never comes back above its stop line (%.1f, stop %.1f)" % [highest, tide.stop_height])


func _survival_seconds(level: Node, props: Dictionary) -> float:
	var start: Vector2 = level.get_node("PlayerStartPoint").global_position
	var tide := await _tide(level, start.y + 800.0, props)
	var deaths := _count_deaths()
	await physics_frames(30)
	await _die_and_respawn(level, tide)
	var ticks := await _frames_until_death(deaths, 1500)
	check(ticks > 0, "the tide eventually reaches a player who stands still")
	return float(ticks) / Engine.physics_ticks_per_second


func test_a_respawned_player_standing_still_survives_the_gap() -> void:
	var level: Node = await load_level(LEVEL)
	var seconds: float = await _survival_seconds(level, {"start_on_ready": true, "speed": 40.0, "restart_delay": 0.5})
	metric("tide_survival_s", seconds)
	check(seconds >= 220.0 / 40.0, "survives at least reset_gap / speed (%.2f s)" % seconds)


func test_a_small_max_gap_does_not_cut_the_respawn_gap() -> void:
	var level: Node = await load_level(LEVEL)
	var seconds: float = await _survival_seconds(level, {"start_on_ready": true, "speed": 40.0, "restart_delay": 0.5, "max_gap": 100.0})
	metric("tide_survival_small_max_gap_s", seconds)
	check(seconds >= 220.0 / 40.0, "max_gap below reset_gap does not shorten the guarantee (%.2f s)" % seconds)


func test_the_reset_uses_the_last_checkpoint() -> void:
	var level: Node = await load_level(LEVEL)
	var checkpoint: Node2D = get_tree().get_nodes_in_group("checkpoints")[0]
	player().global_position = checkpoint.global_position
	player().velocity = Vector2.ZERO
	await physics_frames(30)
	var deaths := _count_deaths()
	var tide := await _tide(level, checkpoint.global_position.y + 40.0, {"start_on_ready": true, "speed": 120.0, "restart_delay": 3.0})
	check(await _frames_until_death(deaths, 200) > 0, "the tide kills at the checkpoint")
	await _wait_alive()
	await physics_frames(2)
	var feet := player().global_position
	check(absf(feet.x - checkpoint.global_position.x) < 40.0, "the player respawns at the checkpoint (%s)" % feet)
	check_near(tide.surface_y() - feet.y, tide.reset_gap, 2.0, "the surface is reset_gap below the checkpoint respawn")


func test_a_respawn_below_the_start_line_returns_to_waiting() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	var origin := LEDGE.y + 600.0
	var tide := await _tide(level, origin, {"start_height": LEDGE.y + 50.0, "speed": 200.0})
	var deaths := _count_deaths()
	await _to_ledge()
	check(tide.is_running(), "the tide started")
	check(await _frames_until_death(deaths, 600) > 0, "and killed")
	await _wait_alive()
	await physics_frames(5)
	check(not tide.is_running(), "after respawning below the start line the tide waits again")
	check(not tide.visible, "and is hidden")
	check_near(tide.surface_y(), origin, 0.0001, "and is back at its origin")
	await _to_ledge()
	check(tide.is_running(), "it starts again at the line")


func test_max_gap_pulls_the_surface_up_without_jumping() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	var tide := await _tide(level, LEDGE.y + 1500.0, {"start_height": LEDGE.y + 50.0, "speed": 40.0, "max_gap": 300.0, "catch_up_speed": 400.0})
	await _to_ledge()
	var largest := 0.0
	var last := tide.surface_y()
	for tick in 300:
		await get_tree().physics_frame
		largest = maxf(largest, last - tide.surface_y())
		last = tide.surface_y()
	metric("tide_largest_step_px", largest)
	var cap := 400.0 / Engine.physics_ticks_per_second
	check(largest <= cap + 0.001, "a tick never moves more than catch_up_speed allows (%.3f)" % largest)
	check(tide.surface_y() - player().global_position.y <= 300.0 + 0.01, "the surface is within max_gap of the feet")
	check(not player().is_dead, "the catch-up does not kill")


func test_a_gate_changes_the_speed_once_and_a_death_restores_it() -> void:
	var level: Node = await load_level(LEVEL)
	_ledge(level)
	var tide := await _tide(level, LEDGE.y + 300.0, {"start_height": LEDGE.y + 50.0, "speed": 40.0})
	var gate: TideGate = load("res://nodes/environment/hazards/tide/TideGate.tscn").instantiate()
	gate.value = 10.0
	gate.position = LEDGE
	level.add_child(gate)
	await _to_ledge()
	await physics_frames(5)
	var from := tide.surface_y()
	await physics_frames(60)
	var rate := (from - tide.surface_y()) * Engine.physics_ticks_per_second / 60.0
	metric("tide_gate_speed_px_s", rate)
	check_near(rate, 10.0, 0.1, "the gate sets the speed")
	player().die()
	await _wait_alive()
	check_near(tide.current_speed, 40.0, 0.0001, "a death restores the speed")

	gate.mode = TideGate.Mode.PAUSE
	gate.value = 2.0
	await _to_ledge()
	await physics_frames(5)
	var held := tide.surface_y()
	await physics_frames(30)
	check_near(tide.surface_y(), held, 0.0001, "the pause gate holds the surface")


func test_a_freed_gate_leaves_nothing_connected_to_the_player() -> void:
	var level: Node = await load_level(LEVEL)
	var before := player().player_death.get_connections().size()
	var gate: TideGate = load("res://nodes/environment/hazards/tide/TideGate.tscn").instantiate()
	level.add_child(gate)
	await physics_frames(2)
	check(player().player_death.get_connections().size() == before + 1, "the gate listens for deaths")
	gate.free()
	check(player().player_death.get_connections().size() == before, "a freed gate stops listening")


func test_a_freed_tide_leaves_nothing_connected_to_the_player() -> void:
	var level: Node = await load_level(LEVEL)
	var before := player().player_death.get_connections().size()
	var tide := await _tide(level, LEDGE.y + 300.0)
	check(player().player_death.get_connections().size() == before + 1, "the tide listens for deaths")
	tide.free()
	check(player().player_death.get_connections().size() == before, "freeing the tide disconnects it")


func test_a_tide_freed_before_its_level_is_ready_does_not_start() -> void:
	var level: Node = await load_level(LEVEL)
	var before := player().player_death.get_connections().size()
	var fresh := Node2D.new()
	var tide: Tide = load("res://nodes/environment/hazards/tide/Tide.tscn").instantiate()
	fresh.add_child(tide)
	level.add_child(fresh)
	fresh.free()
	await physics_frames(2)
	check(player().player_death.get_connections().size() == before, "a tide freed while waiting never connects")
