extends "res://tests/routes/level10_route.gd"
## Level 10 "Thermal": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_first_glides() -> void:
	await check_leg_alone(1)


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


func _shifted(stage: int, tiles: float) -> Array[Vector3]:
	var windows := FERRY_WINDOWS.duplicate()
	windows[stage] += Vector3(tiles, tiles, 0.0)
	return windows


func _ticks_per_tile() -> float:
	await begin()
	await respawn_at(4)
	var deck := deck_near(222.0, -6)
	var start := deck.global_position.x
	await wait(10)
	return 10.0 * T / absf(deck.global_position.x - start)


func test_chimney() -> void:
	await check_leg_alone(2)


func test_crosswind() -> void:
	await check_leg_alone(3)


func test_ferry() -> void:
	await check_leg_alone(4)


func test_gallery() -> void:
	await check_leg_alone(5)


func test_kite() -> void:
	await check_leg_alone(6)


func test_kite_again() -> void:
	await check_leg_alone(7)


func test_descent() -> void:
	await check_leg_alone(8)


func test_the_chimney_saw_leaves_a_short_window() -> void:
	var delays := range(8, 28)
	var results := await _sweep(play_chimney, delays, 2)
	var band := _band(results, delays.find(CHIMNEY_DELAY))
	check(band >= 2, "the chimney can be started within %d adjoining ticks" % band)
	metric("chimney_band_ticks", band)


func _check_ferry_stage(stage: int) -> void:
	var steps := range(-4, 5)
	var tile_ticks: float = await _ticks_per_tile()
	var results := await _sweep(func(step: int) -> bool: return await play_ferry(_shifted(stage, step * 0.5)), steps, 4)
	var band := _band(results, steps.find(0))
	check(band >= 1, "ferry stage %d can be left within %d adjoining half tiles of deck travel" % [stage, band])
	metric("ferry_%d_band_ticks" % stage, roundi(band * 0.5 * tile_ticks))


func test_ferry_stage_0_has_slack() -> void:
	await _check_ferry_stage(0)


func test_ferry_stage_1_has_slack() -> void:
	await _check_ferry_stage(1)


func test_ferry_stage_2_has_slack() -> void:
	await _check_ferry_stage(2)


func test_ferry_stage_3_has_slack() -> void:
	await _check_ferry_stage(3)


func test_the_headwind_leaves_a_short_calm() -> void:
	var offsets := range(0, 22, 2)
	var results := await _sweep(play_crosswind, offsets, 3)
	var band := _band(results, offsets.find(GUST_OFFSET))
	check(band >= 2, "the calm can be used within %d adjoining 2-tick steps" % band)
	metric("crosswind_band_ticks", band * 2)


func test_the_saws_leave_a_short_window_in_the_descent() -> void:
	var waits := range(126, 148)
	var results := await _sweep(play_descent, waits, 8)
	var band := _band(results, waits.find(DESCENT_WAIT))
	check(band >= 2, "the descent can start within %d adjoining ticks" % band)
	metric("descent_band_ticks", band)


func test_a_steady_glide_through_the_gallery_is_shot_into_the_spikes() -> void:
	await begin()
	await respawn_at(5)
	await play_gallery(false)
	check(deaths > 0, "holding the glide straight through the gallery survives")


func test_the_dive_from_a_shot_has_slack() -> void:
	var ticks := range(8, 24, 2)
	var results := await _sweep(func(dive: int) -> bool:
		dive_ticks = dive
		return await play_gallery(), ticks, 5)
	dive_ticks = DIVE_TICKS
	var band := _band(results, ticks.find(DIVE_TICKS))
	check(band >= 2, "the dive can last %d adjoining 2-tick steps" % band)
	metric("gallery_dive_band_ticks", band * 2)
