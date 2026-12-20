extends "res://tests/routes/level12_route.gd"
## Level 12 "Summit": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const EXIT_CELL := Vector2(557.5, 28)
const CHECKPOINT_CELLS: Array[Vector2] = [Vector2(52.5, 99), Vector2(134.5, 87), Vector2(172.5, 87), Vector2(202.5, 87), Vector2(222.5, 71), Vector2(244.5, 71), Vector2(293.5, 71), Vector2(322.5, 71), Vector2(414.5, 79), Vector2(441.5, 60), Vector2(470.5, 60), Vector2(490.5, 44)]


func _band(results: Array[bool], index: int) -> int:
	if index < 0 or not results[index]:
		return 0
	var low := index
	while low > 0 and results[low - 1]:
		low -= 1
	var high := index
	while high < results.size() - 1 and results[high + 1]:
		high += 1
	return high - low + 1


func _sweep(play: Callable, values: Array, leg_index: int) -> Array[bool]:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await respawn_at(leg_index)
		var ok: bool = await play.call(value)
		results.append(ok and deaths == 0)
		await release_inputs()
	return results


func _margin(play: Callable, values: Array, leg_index: int, baseline: Variant, metric_name: String) -> int:
	var band := _band(await _sweep(play, values, leg_index), values.find(baseline))
	metric(metric_name, band)
	return band


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_dash_and_glide() -> void:
	await check_leg_alone(0)


func test_spring_and_rail() -> void:
	await check_leg_alone(1)


func test_crate_and_plate() -> void:
	await check_leg_alone(2)


func test_storm_wall() -> void:
	await check_leg_alone(3)


func test_updraft() -> void:
	await check_leg_alone(4)


func test_second_wall() -> void:
	await check_leg_alone(5)


func test_bull_pit() -> void:
	await check_leg_alone(6)


func test_hound() -> void:
	await check_leg_alone(7)


func test_relay() -> void:
	await check_leg_alone(8)


func test_spring_climb() -> void:
	await check_leg_alone(9)


func test_face_wall() -> void:
	await check_leg_alone(10)


func test_face_updraft() -> void:
	await check_leg_alone(11)


func test_summit() -> void:
	await check_leg_alone(12)


func test_margin_dash_and_glide() -> void:
	var band := await _margin(play_dash_and_glide, range(0, 31), 0, DASH_DELAY, "dash_and_glide_band_ticks")
	check(band >= 4, "the first dash may come at any of %d ticks in a row" % band)


func test_margin_wall() -> void:
	var band := await _margin(func(delay: int) -> bool: return await play_wall(184.5, delay), range(0, 31), 3, WALL_DELAY, "wall_band_ticks")
	check(band >= 4, "the dash through the wind may come at any of %d ticks in a row" % band)


func test_margin_bull_pit() -> void:
	var band := await _margin(play_bull_pit, range(270, 290).map(func(cell_x: int) -> float: return cell_x), 6, CHARGE_AT, "bull_pit_band_cells")
	check(band >= 3, "the jump over the charging ram works at any of %d cells in a row" % band)


func test_margin_hound() -> void:
	var band := await _margin(play_hound, range(0, 31), 7, HOUND_DELAY, "hound_band_ticks")
	check(band >= 4, "the dash past the hound may start at any of %d ticks in a row" % band)


func test_margin_relay() -> void:
	var band := await _margin(play_relay, range(0, 241, 20), 8, RELAY_STAND, "relay_band_steps")
	check(band >= 3, "standing on the plate for any of %d steps of 20 ticks in a row opens the gate in time" % band)


func test_the_gate_needs_the_echo() -> void:
	await begin()
	await respawn_at(8)
	var played := await play_relay(0)
	check(not played or deaths > 0, "a player who does not wait on the plate does not get through the gate")


func test_structure() -> void:
	await begin()
	check(level is LevelManager, "the scene's root is a LevelManager")
	check(level.level_name == "Level 12", "the level is named Level 12")
	var exit := level.get_node_or_null("LevelDoneArea") as Node2D
	check(exit != null and exit.global_position.distance_to(EXIT_CELL * T) < 24.0, "the exit sits at %s" % EXIT_CELL)
	check(checkpoints().size() == CHECKPOINT_CELLS.size(), "the level has %d checkpoints" % CHECKPOINT_CELLS.size())
	for cell_at in CHECKPOINT_CELLS:
		check(checkpoint_at(cell_at).global_position.distance_to(cell_at * T) < 24.0, "a checkpoint stands at %s" % cell_at)
	var abilities := player().abilities
	check(abilities.has(PlayerAbilities.Ability.DASH) and abilities.has(PlayerAbilities.Ability.GLIDE) and abilities.has(PlayerAbilities.Ability.SLAM), "the player starts with dash, glide and slam")
	var background: Node = level.get_node("Background")
	check(background.scenery == background.Scenery.SUMMIT, "the summit scenery")


func test_every_checkpoint_is_a_safe_respawn() -> void:
	for index in range(1, leg_count()):
		await begin()
		await respawn_at(index)
		var arrived := player().global_position
		await wait(ticks(4.0))
		check(deaths == 0, "standing 4 s after respawning at checkpoint %d is safe (%d deaths)" % [index, deaths])
		check(player().global_position.distance_to(arrived) < 8.0, "the player stays put at checkpoint %d" % index)
