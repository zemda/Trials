extends "res://tests/cases/rope_test.gd"

const SEGMENTS := 10
const RUN_TICKS := 60


func test_press_just_before_the_rope_still_grabs() -> void:
	var first := await _first_press_tick_in_reach()
	var seen := await _run_past_the_rope(first)
	for early in [1, 4, 8]:
		var grabbed_at := await _run_past_the_rope(first - early)
		metric("grab_delay_ticks_pressed_%d_early" % early, grabbed_at - seen)
		check(grabbed_at == seen, "a press %d ticks early grabbed at tick %d, the earliest grab is at %d"
				% [early, grabbed_at, seen])


func test_press_in_reach_grabs_as_fast_as_before() -> void:
	var first := await _first_press_tick_in_reach()
	var seen := await _run_past_the_rope(first)
	var later := await _run_past_the_rope(first + 3)
	check(later - (first + 3) == seen - first, "a press in reach took %d ticks to grab, the first one took %d"
			% [later - (first + 3), seen - first])


func test_stale_press_does_not_grab() -> void:
	var first := await _first_press_tick_in_reach()
	var grabbed_at := await _run_past_the_rope(first - 14)
	check(grabbed_at == -1, "a press 14 ticks early still grabbed the rope (tick %d)" % grabbed_at)


func test_buffer_can_be_switched_off() -> void:
	var first := await _first_press_tick_in_reach()
	var grabbed_at := await _run_past_the_rope(first - 2, 0.0)
	check(grabbed_at == -1, "with no buffer a press 2 ticks early grabbed the rope (tick %d)" % grabbed_at)


func test_grab_zone_reaches_past_the_body() -> void:
	var widest := -1.0
	for gap in [0.0, 4.0, 8.0, 11.0, 14.0, 20.0]:
		var held := await _grab_standing_beside(gap)
		if held:
			widest = gap
		check(held == (gap <= 11.0), "a gap of %.0f px between body and rope %s"
				% [gap, "grabbed" if held else "did not grab"])
	metric("widest_gap_grabbed_px", widest)


func test_rope_glows_only_while_it_can_be_grabbed() -> void:
	await build_arena(SEGMENTS)
	_add_floor()
	await spawn_player(_floor_point() + Vector2(-120.0, 0.0))
	await physics_frames(20)
	check(is_zero_approx(_glow()), "the rope glows with the player 120 px away (%.2f)" % _glow())
	swinger.global_position = _floor_point() + Vector2(10.0, 0.0)
	await physics_frames(12)
	check(is_equal_approx(_glow(), 1.0), "the rope does not glow with the player in reach (%.2f)" % _glow())
	await press_for_one_frame("attach_rope")
	await physics_frames(12)
	check(rope.is_held(), "the player did not grab the glowing rope")
	check(is_zero_approx(_glow()), "the rope still glows while held (%.2f)" % _glow())
	free_arena()


func _glow() -> float:
	return rope.get("_reach_glow")


func _floor_point() -> Vector2:
	return anchor_position() + Vector2(0.0, rope.max_held_length() + Rope.GRIP_HEIGHT)


func _add_floor() -> void:
	var top := _floor_point()
	add_wall(Rect2(top.x - 400.0, top.y, 800.0, 32.0))


func _first_press_tick_in_reach() -> int:
	var first := -1
	for press_tick in range(20, RUN_TICKS):
		if await _run_past_the_rope(press_tick, 0.0) != -1:
			first = press_tick
			break
	check(first > 24, "the run reached the rope too soon to test early presses (tick %d)" % first)
	return first


func _run_past_the_rope(press_tick: int, buffer := -1.0) -> int:
	await _start_running()
	if buffer >= 0.0:
		swinger.movement_data = swinger.movement_data.duplicate()
		swinger.movement_data.rope_grab_buffer = buffer
	var grabbed_at := -1
	for tick in RUN_TICKS:
		if tick == press_tick:
			press("attach_rope")
		elif tick == press_tick + 1:
			release("attach_rope")
		if rope.is_held():
			grabbed_at = tick
			break
		await physics_frames(1)
	release("attach_rope")
	_hold_direction(0)
	free_arena()
	return grabbed_at


func _start_running() -> void:
	await build_arena(SEGMENTS)
	_add_floor()
	await spawn_player(_floor_point() + Vector2(-130.0, 0.0))
	await physics_frames(10)
	_hold_direction(1)


func _grab_standing_beside(gap: float) -> bool:
	await build_arena(SEGMENTS)
	_add_floor()
	await spawn_player(_floor_point())
	var half_width := player_box(swinger).size.x / 2.0
	swinger.global_position.x = anchor_position().x - half_width - gap
	await physics_frames(10)
	await press_for_one_frame("attach_rope")
	await physics_frames(2)
	var held := rope.is_held()
	free_arena()
	return held


func _hold_direction(direction: int) -> void:
	if direction > 0:
		press("move_right")
	else:
		release("move_right")
	if direction < 0:
		press("move_left")
	else:
		release("move_left")
