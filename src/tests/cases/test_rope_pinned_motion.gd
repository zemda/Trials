extends "res://tests/cases/rope_test.gd"
## Short ropes must keep moving exactly as recorded. Rerecord only on purpose:
##   tools/test.sh --filter=test_rope_pinned_motion --record-rope-pin

const RECORDING := "res://tests/fixtures/rope_pinned_motion.txt"
const PLAYER_EVERY := 3
const ROPE_EVERY := 10
const TOLERANCE := 0.01

var _lines: PackedStringArray = []


func test_short_ropes_move_as_recorded() -> void:
	_lines.clear()
	for count in [10, 8]:
		await _pump_climb_and_jump(count)
	await _grab_from_the_side()
	await _grab_below_the_end()
	await _swing_into_a_wall()

	if OS.get_cmdline_user_args().has("--record-rope-pin"):
		var file := FileAccess.open(RECORDING, FileAccess.WRITE)
		file.store_string("\n".join(_lines) + "\n")
		file.close()
		print("RECORDED ", _lines.size(), " lines to ", RECORDING)
		return

	var expected := FileAccess.get_file_as_string(RECORDING).strip_edges().split("\n")
	metric("recorded_lines", expected.size())
	if not check(expected.size() == _lines.size(), "recorded %d lines, the run gave %d" % [expected.size(), _lines.size()]):
		return
	var worst := 0.0
	var first_off := ""
	for i in expected.size():
		var want := expected[i].split(" ")
		var got := _lines[i].split(" ")
		if want.size() != got.size() or want[0] != got[0] or want[1] != got[1]:
			check(false, "line %d is %s, recorded %s" % [i + 1, _lines[i], expected[i]])
			return
		for j in range(2, want.size()):
			var off := absf(float(want[j]) - float(got[j]))
			if off > worst:
				worst = off
			if off > TOLERANCE and first_off == "":
				first_off = "line %d: %s, recorded %s" % [i + 1, _lines[i], expected[i]]
	metric("largest_difference", snappedf(worst, 0.00001))
	check(first_off == "", "the motion changed, first at " + first_off)


func _pump_climb_and_jump(count: int) -> void:
	await build_arena(count)
	await attach_at_bottom()
	var tag := "pump%d" % count
	for tick in 420:
		_hold(tick < 170 or (tick >= 245 and tick < 320), tick >= 215 and tick < 245)
		_climb(&"climb_rope_up", tick >= 150 and tick < 170)
		_climb(&"climb_rope_down", tick >= 200 and tick < 215)
		if tick == 320:
			press("jump_off_rope")
			_hold_direction(1)
		if tick == 321:
			release("jump_off_rope")
		await physics_frames(1)
		_record(tag, tick)
	_hold_direction(0)
	free_arena()


func _grab_from_the_side() -> void:
	await build_arena(10)
	await spawn_player(anchor_position() + Vector2(-40.0, rope.max_held_length() + Rope.GRIP_HEIGHT))
	swinger.velocity = Vector2(220.0, 0.0)
	_hold_direction(1)
	var pressed := false
	for tick in 200:
		if not pressed and rope.is_in_reach(swinger) and swinger.global_position.x > anchor_position().x - 4.0:
			press("attach_rope")
			pressed = true
		elif pressed:
			release("attach_rope")
		if tick >= 30:
			pump()
		if tick == 160:
			press("jump_off_rope")
		if tick == 161:
			release("jump_off_rope")
		await physics_frames(1)
		_record("side", tick)
	_hold_direction(0)
	free_arena()


func _grab_below_the_end() -> void:
	await build_arena(10)
	await spawn_player(anchor_position() + Vector2(0.0, rope.max_held_length() + Rope.GRIP_HEIGHT + 14.0))
	swinger.velocity = Vector2(0.0, -300.0)
	await press_for_one_frame("attach_rope")
	for tick in 60:
		await physics_frames(1)
		_record("below", tick)
	free_arena()


func _swing_into_a_wall() -> void:
	await build_arena(10)
	add_wall(Rect2(anchor_position().x + 40.0, anchor_position().y - 100.0, 64.0, 300.0))
	await attach_at_bottom()
	for tick in 200:
		pump()
		await physics_frames(1)
		_record("wall", tick)
	stop_pumping()
	free_arena()


func _hold(forward: bool, against: bool) -> void:
	if forward:
		pump()
	elif against:
		pump(true)
	else:
		stop_pumping()


func _climb(action: StringName, held: bool) -> void:
	if held:
		press(action)
	else:
		release(action)


func _record(tag: String, tick: int) -> void:
	var anchor := anchor_position()
	if tick % PLAYER_EVERY == 0:
		var at := swinger.global_position - anchor
		_lines.append("%s %d %.4f %.4f %.4f %.4f %d %.4f" % [tag, tick, at.x, at.y, swinger.velocity.x, swinger.velocity.y,
				int(rope.is_held()), rope.held_length()])
	if tick % ROPE_EVERY == 0:
		var values := PackedStringArray()
		for point in rope.point_positions():
			values.append("%.4f %.4f" % [point.x - anchor.x, point.y - anchor.y])
		_lines.append("%s_rope %d %s" % [tag, tick, " ".join(values)])
