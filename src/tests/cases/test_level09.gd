extends "res://tests/routes/level09_route.gd"
## Level 9 "Lode": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const SWEEP_STEP := 2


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


func _sweep(set_value: Callable, values: Array, leg_index: int) -> Array[bool]:
	var results: Array[bool] = []
	for value in values:
		await begin()
		await respawn_at(leg_index)
		set_value.call(value)
		results.append(await attempt(leg_index) and deaths == 0)
		await release_inputs()
	return results


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_shrine() -> void:
	await check_leg_alone(0)


func test_crystal_line() -> void:
	await check_leg_alone(1)


func test_saw_gallery() -> void:
	await check_leg_alone(2)


func test_thread() -> void:
	await check_leg_alone(3)


func test_rail_thread() -> void:
	await check_leg_alone(4)


func test_kennel() -> void:
	await check_leg_alone(5)


func test_crusher_lane() -> void:
	await check_leg_alone(6)


func test_lode() -> void:
	await check_leg_alone(7)


func test_the_first_gap_is_too_wide_to_jump() -> void:
	await begin()
	await run_to(13.0)
	await run_and_jump_at(16.0)
	await until(func() -> bool: return deaths > 0, 200)
	check(deaths > 0, "a jump without the dash does not clear the first gap")
	await release_inputs()


func test_margin_crystal_line() -> void:
	var delays: Array = range(0, 13)
	var results := await _sweep(func(value: int) -> void: crystal_delay = value, delays, 1)
	var band := _band(results, CRYSTAL_DELAY)
	metric("crystal_delay_band_ticks", band)
	check(band >= 6, "the crystal line tolerates the first dash at any of %d ticks in a row" % band)


func test_margin_saw_gallery() -> void:
	var ticks: Array = range(0, 77, SWEEP_STEP)
	var results := await _sweep(func(value: int) -> void: gallery_start_tick = value, ticks, 2)
	var band := _band(results, ticks.find(GALLERY_START_TICK)) * SWEEP_STEP
	metric("gallery_band_ticks", band)
	check(band >= 6, "the gallery clears from any start in a window of %d ticks" % band)


func test_margin_kennel() -> void:
	var ticks: Array = range(0, 60, SWEEP_STEP)
	var results := await _sweep(func(value: int) -> void: kennel_start_tick = value, ticks, 5)
	var share := results.count(true) / float(results.size())
	metric("kennel_safe_share", snappedf(share, 0.01))
	check(share >= 0.3, "the kennel clears from %d%% of the beat" % roundi(share * 100.0))


func test_margin_crusher_lane() -> void:
	var ticks: Array = range(0, 54)
	var results := await _sweep(func(value: int) -> void: lane_start_tick = value, ticks, 6)
	var band := _band(results, LANE_START_TICK)
	metric("lane_band_ticks", band)
	check(band >= 6, "the crusher lane clears from any start in a window of %d ticks" % band)

