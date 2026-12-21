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


func _hold_direction(direction: int) -> void:
	if direction > 0:
		press("move_right")
	else:
		release("move_right")
	if direction < 0:
		press("move_left")
	else:
		release("move_left")
