extends EchoTest

const MAP := """
name: Echo Replay
origin: 0,-16
map:
################################################################################
#F                                                                             #
#                                                                              #
#                                                                              #
#                                              HHH                             #
#                                                                              #
#                                                                              #
#                                                                              #
#                       R                                                      #
#                                                                              #
#                                                                              #
#                                                                              #
#                                                                              #
#   S  E                                                                    e  #
################################################################################
################################################################################
objects:
@24,-8 segment_count=8
@7,-3 delay=1.0
"""

var _roped := 0
var _hooked := 0
var _echo_lines := 0
var _echo_rig_modes := {}


func test_echo_is_where_the_player_was_delay_ticks_ago() -> void:
	GameOptions.set_rig_enabled(true)
	_echo_rig_modes.clear()
	await open(MAP, "replay_exact")
	await _scripted_run()
	check(_roped > 10, "the run swung on the rope (%d ticks)" % _roped)
	check(_hooked > 10, "the run hung on the hook (%d ticks)" % _hooked)
	check(_echo_lines > 20, "the echo drew the rope and hook lines it replayed (%d ticks)" % _echo_lines)
	check(_echo_rig_modes.has(&"ROPE"), "the echo rig entered ROPE mode")
	check(_echo_rig_modes.has(&"HANG"), "the echo rig entered HANG mode")
	check(compared > 300, "the echo was compared on enough ticks (%d)" % compared)
	check_near(worst_error, 0.0, 0.001, "largest distance between the echo and the player delay ticks before, px")
	metric("compared_ticks", compared)
	metric("largest_error_px", worst_error)


func test_echo_falls_back_when_rig_disabled() -> void:
	GameOptions.set_rig_enabled(false)
	await open(MAP, "replay_rig_off")
	await hold([&"move_right"], 90)
	check(not echoes().is_empty(), "an echo woke up with rig off")
	for echo in echoes():
		check(echo.rig() == null, "echo has no rig when rig_enabled is off")
		check(echo.get_node("View/Sprite").visible, "echo sprite stays visible when rig_enabled is off")
	GameOptions.set_rig_enabled(true)


func test_nothing_is_recorded_without_a_shrine() -> void:
	await open(MAP.replace("E", " ").replace("@7,-3 delay=1.0", ""), "replay_no_shrine")
	await hold([&"move_right"], 90)
	check(director() == null, "a level without a shrine made an echo director")
	check(get_tree().get_nodes_in_group(&"echo").is_empty(), "a level without a shrine has echoes")
	var level01: Node = await load_level("res://levels/level01/Level01.tscn")
	check(not level01.has_meta(EchoDirector.META), "level 1 made an echo director")


func test_the_same_run_gives_the_same_echo() -> void:
	var first := await _trace("replay_det_a")
	var second := await _trace("replay_det_b")
	check(first.size() > 200, "the trace is long enough (%d)" % first.size())
	check(first == second, "two runs with the same input give the same echo path")


func test_cost_per_tick_with_one_and_three_echoes() -> void:
	await open(_long_map("delay=1.0"), "replay_cost_one")
	var one := await _measure()
	await open(_long_map("delay=0.6 count=3 spacing=0.3"), "replay_cost_three")
	var three := await _measure()
	metric("usec_per_tick_one_echo", one)
	metric("usec_per_tick_three_echoes", three)
	check(one < 300.0, "one echo costs %.1f us per tick" % one)
	check(three < 600.0, "three echoes cost %.1f us per tick" % three)


func _long_map(shrine: String) -> String:
	var wall := "#".repeat(240)
	var air := "#" + " ".repeat(238) + "#"
	var rows := [wall, "#F" + " ".repeat(237) + "#"]
	for i in 6:
		rows.append(air)
	rows.append("#   S  E" + " ".repeat(231) + "#")
	rows.append(wall)
	rows.append(wall)
	return "name: Echo Cost\norigin: 0,-11\nmap:\n%s\nobjects:\n@7,-3 %s\n" % ["\n".join(rows), shrine]


func _measure() -> float:
	var made := director()
	await hold([&"move_right"], 60)
	made.usec_total = 0
	made.ticks_measured = 0
	for i in 12:
		await hold([&"move_right"], 40)
		await hold([&"move_right", &"move_up"], 20)
	check(deaths == 0 and made.ticks_measured >= 600, "measured %d ticks with echoes awake" % made.ticks_measured)
	return float(made.usec_total) / maxi(made.ticks_measured, 1)


func _trace(label: String) -> Array:
	await open(MAP, label)
	var trace := []
	for step in [[[&"move_right"], 70], [[&"move_right", &"move_up"], 25], [[&"move_right"], 30], [[], 20],
			[[&"move_right", &"move_up"], 30], [[&"move_right"], 80], [[], 40]]:
		for i in step[1]:
			await hold(step[0], 1)
			for echo in echoes():
				trace.append([director().clock, echo.global_position, echo.state])
	return trace


func _scripted_run() -> void:
	var body := player()
	var hook := body.get_node("GrapplingHook")
	var count := func() -> void:
		if body.is_attached_to_rope:
			_roped += 1
		if hook.is_hooked():
			_hooked += 1
		for echo in echoes():
			if echo.get_node("Line").visible:
				_echo_lines += 1
			if echo.rig() != null:
				_echo_rig_modes[echo.rig().get_node("Modes").current_state.state_name] = true
	var counting := func(done: Callable) -> Callable:
		return func() -> bool:
			count.call()
			return done.call()
	var rope := level.get_node("Ropes/Rope") as Rope
	await run_until(counting.call(func() -> bool: return body.global_position.x >= 330.0), 200, [&"move_right"])
	await run_until(counting.call(func() -> bool: return rope.is_in_reach(body)), 40, [&"move_right", &"move_up"])
	await between_ticks()
	await run_until(counting.call(func() -> bool: return body.is_attached_to_rope), 20, [&"move_right", &"attach_rope"])
	await run_until(counting.call(func() -> bool: return false), 50, [&"move_right"])
	await between_ticks()
	await run_until(counting.call(func() -> bool: return not body.is_attached_to_rope), 10, [&"jump_off_rope"])
	await run_until(counting.call(func() -> bool: return body.is_on_floor()), 120, [&"move_right"])
	await run_until(counting.call(func() -> bool: return body.global_position.x >= 690.0), 200, [&"move_right"])
	var point: HookPoint = level.get_node("HookPoints/HookPoint")
	await shoot_hook(point.get_node("CollisionShape2D").global_position)
	await run_until(counting.call(func() -> bool: return false), 70, [&"grapple", &"move_right"])
	await run_until(counting.call(func() -> bool: return body.global_position.x >= 1240.0), 400, [&"move_right"])
	await run_until(counting.call(func() -> bool: return echoes().is_empty()), 240, [])
	check(echoes().is_empty(), "the echo dissolved at the ward")
