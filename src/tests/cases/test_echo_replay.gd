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
