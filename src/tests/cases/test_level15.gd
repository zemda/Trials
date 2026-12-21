extends "res://tests/routes/level15_route.gd"
## Level 15 "Belfry": each leg alone from its checkpoint and the whole run.



func _without(id: StringName) -> void:
	var names: Array[String] = ["dash", "glide", "slam", "recall"]
	names.erase(String(id))
	player().abilities.set_all(AbilityCatalog.flags_from(",".join(names)))


func _alone(index: int, ability: StringName = &"") -> void:
	await begin()
	await respawn_at(index)
	if ability != &"":
		_without(ability)


func _margin(play: Callable, values: Array, leg_index: int, baseline: Variant, metric_name: String) -> void:
	var band := await RouteMargin.new(self).band(play, values, leg_index, baseline, metric_name)
	check(band >= 4, "%s: %d" % [metric_name, band])


func _bell_to_the_end(slam_delay := 0, recall_delay := 0) -> bool:
	var done := await play_great_bell(24, slam_delay, recall_delay)
	for i in 600:
		if get_tree().current_scene is EndScreen:
			break
		await wait(1)
	return done


func test_route_clears_the_level() -> void:
	retry_limit = 0
	await begin()
	await check_play()


func test_the_great_bell_after_a_death() -> void:
	await begin()
	await respawn_at(8)
	player().die()
	await wait(120)
	deaths = 0
	check(await play_great_bell(), "after a death: %s" % failure)


func test_margin_vault() -> void:
	await _margin(func(lag: int) -> bool: return await play_vault(23.5, 51.0, 0, lag), range(0, 31), 0, 0, "vault_lag_band")


func test_margin_ferris_k1() -> void:
	await _margin(func(w: int) -> bool: return await play_ferris_shaft(w), range(0, 31), 1, 0, "ferris_k1_band")


func test_margin_ferris_k4() -> void:
	await _margin(func(w: int) -> bool: return await play_ferris_shaft(0, w), range(0, 31), 1, 0, "ferris_k4_band")


func test_margin_gear_stair() -> void:
	await _margin(play_gear_stair, range(0, 31), 2, 0, "gear_stair_band")


func test_margin_bell_floors() -> void:
	await _margin(play_bell_floors, range(62, 69), 3, 65, "bell_floors_band")


func test_margin_ropes() -> void:
	await _margin(func(shift: float) -> bool: return await play_ropes(ROPE_RELEASES, shift), RouteMargin.around(0.0, 6), 4, 0.0, "ropes_band")


func test_margin_islands() -> void:
	await _margin(func(g: int) -> bool: return await play_islands(ISLAND_DELAY, g), range(0, 31), 5, ISLAND_GLIDE, "islands_band")


func test_margin_striking_hour() -> void:
	await _margin(func(lag: int) -> bool: return await play_striking_hour([0, 0, 0], 0, 0, lag), range(0, 31), 6, 0, "striking_hour_band")


func test_margin_nave_first() -> void:
	await _margin(func(d: int) -> bool: return await play_nave([d, NAVE_DELAYS[1], NAVE_DELAYS[2]]), range(NAVE_DELAYS[0] - 8, NAVE_DELAYS[0] + 9), 7, NAVE_DELAYS[0], "nave_first_band")


func test_margin_nave_second() -> void:
	await _margin(func(d: int) -> bool: return await play_nave([NAVE_DELAYS[0], d, NAVE_DELAYS[2]]), range(NAVE_DELAYS[1] - 8, NAVE_DELAYS[1] + 9), 7, NAVE_DELAYS[1], "nave_second_band")


func test_margin_nave_third() -> void:
	await _margin(func(d: int) -> bool: return await play_nave([NAVE_DELAYS[0], NAVE_DELAYS[1], d]), range(NAVE_DELAYS[2] - 8, NAVE_DELAYS[2] + 9), 7, NAVE_DELAYS[2], "nave_third_band")


func test_margin_great_bell_slam() -> void:
	session.watchdog_frames = 240000
	await _margin(func(d: int) -> bool: return await _bell_to_the_end(d), range(0, 25, 3), 8, 0, "bell_slam_band")


func test_margin_great_bell_recall() -> void:
	session.watchdog_frames = 240000
	await _margin(func(d: int) -> bool: return await _bell_to_the_end(0, d), range(0, 25, 3), 8, 0, "bell_recall_band")


func test_no_recall_stays_behind_the_first_gate() -> void:
	await begin()
	await run_to(23.5, -1)
	hold(1)
	var through := await until(func() -> bool: return cell().x > 51.0, 400)
	await release_inputs()
	check(not through, "without the recall the vault gate holds")


func test_no_dash_kills_the_ferris_shaft() -> void:
	await _alone(1, PlayerAbilities.DASH)
	await play_ferris_shaft()
	check(deaths > 0 or not level.is_completed(), "the shaft needs the dash")
	check(deaths > 0 or cell().x < 105.0, "no dash, no far side")


func test_no_dash_kills_the_gear_stair() -> void:
	await _alone(2, PlayerAbilities.DASH)
	var cleared := await play_gear_stair()
	check(not cleared, "the stair needs the dash")


func test_no_dash_kills_the_ropes() -> void:
	await _alone(4, PlayerAbilities.DASH)
	var cleared := await play_ropes(ROPE_RELEASES)
	check(not cleared or deaths > 0, "the ropes need the dash")


func test_no_slam_leaves_the_bell_floors_shut() -> void:
	await _alone(3, PlayerAbilities.SLAM)
	var cleared := await play_bell_floors()
	check(not cleared or deaths > 0, "the bell floors need the slam")


func test_no_glide_misses_the_last_island() -> void:
	await _alone(5, PlayerAbilities.GLIDE)
	var cleared := await play_islands(ISLAND_DELAY, ISLAND_GLIDE)
	check(not cleared or deaths > 0, "gap five needs the glide")


func test_no_glide_misses_the_nave() -> void:
	await _alone(7, PlayerAbilities.GLIDE)
	var cleared := await play_nave(NAVE_DELAYS)
	check(not cleared or deaths > 0, "the nave needs the glide")


func test_no_recall_shuts_the_striking_hour() -> void:
	await _alone(6, PlayerAbilities.RECALL)
	var cleared := await play_striking_hour()
	check(not cleared or deaths > 0, "the second bay needs the recall")


func test_the_great_bell_without_the_recall() -> void:
	await _alone(8)
	var done := await play_great_bell(24, 0, 0, false)
	await wait(60)
	check(not level.is_completed(), "slamming without the recall does not open the exit: %s" % done)


func test_the_great_bell_late_recall() -> void:
	await _alone(8)
	var done := await play_great_bell(24, 0, 200)
	check(not done or not level.is_completed(), "a recall long after the slam misses the gate")


func test_walking_onto_the_plate_leaves_the_gate_shut() -> void:
	await _alone(8)
	var bell: Pendulum = nearest("Pendulum", Vector2(593, 90))
	var plate: SwitchPlate = nearest("SwitchPlate", Vector2(603, 106))
	await wait_for_clapper(bell, 1, 24)
	await stand_at(604.0)
	check(not plate.is_on(), "standing at the foot does not press the plate")


func test_a_wall_jump_never_reaches_the_beam() -> void:
	await _alone(8)
	await stand_at(604.0)
	hold(-1)
	for i in 6:
		await jump()
		await wait(20)
	await release_inputs()
	check(cell().y > 100.0, "the beam is out of reach without the cog")


func test_shrine_vault() -> void:
	await check_leg_alone(0)


func test_ferris_shaft() -> void:
	await check_leg_alone(1)


func test_gear_stair() -> void:
	await check_leg_alone(2)


func test_bell_floors() -> void:
	await check_leg_alone(3)


func test_bell_ropes() -> void:
	await check_leg_alone(4)


func test_clapper_islands() -> void:
	await check_leg_alone(5)


func test_striking_hour() -> void:
	await check_leg_alone(6)


func test_nave() -> void:
	await check_leg_alone(7)


func test_great_bell() -> void:
	await check_leg_alone(8)

