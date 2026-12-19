extends EchoTest

const WIDTH := 90
const FLOOR_Y := -35.0
const SHRINE_X := 9
const INSIDE_X := 30
const WARD_X := 50
const AFTER_X := 60


func _map(shrine: String = "delay=1.0", marks: Dictionary = {}) -> String:
	var all := {3: "S", 5: "C", SHRINE_X: "E", INSIDE_X: "C", WARD_X: "e", AFTER_X: "C"}
	all.merge(marks, true)
	var wall := "#".repeat(WIDTH)
	var air := "#" + " ".repeat(WIDTH - 2) + "#"
	var floor_row := "#"
	for x in range(1, WIDTH - 1):
		floor_row += str(all.get(x, " "))
	floor_row += "#"
	var rows := [wall, "#" + " ".repeat(WIDTH - 3) + "F#", air, air, air, air, air, floor_row, wall, wall]
	return "name: Echo Rules\norigin: 0,-%d\nmap:\n%s\nobjects:\n@%d,-3 %s\n" % [rows.size(),
			"\n".join(rows), SHRINE_X, shrine]


func _x(cell: int) -> float:
	return cell * TILE_SIZE + TILE_SIZE / 2.0


func _shrine() -> EchoShrine:
	return shrines()[0]


func _run_to(x: float, limit := 400) -> int:
	return await run_until(func() -> bool: return player().global_position.x >= x or player().is_dead, limit, [&"move_right"])


func _respawn() -> void:
	await run_until(func() -> bool: return not player().is_dead and director().is_live(), 240)
	await wait(1)


func _die_and_respawn() -> void:
	player().die()
	await _respawn()


func test_wake_has_a_grace_then_touching_kills() -> void:
	await open(_map("delay=1.0 grace=0.5"), "rules_grace")
	var shrine := _shrine()
	await run_until(func() -> bool: return shrine.phase == EchoShrine.Phase.AWAKE, 200, [&"move_right"])
	var made := director()
	var woke := made.clock
	if not check(echoes().size() == 1, "the shrine woke one echo"):
		return
	var echo := echoes()[0]
	check(echo.state == Echo.State.FORMING, "the echo starts by tearing itself out")
	check(echo.global_position.distance_to(player().global_position) < 6.0, "the echo forms on the player")
	check(absf(echo.global_position.x - shrine.global_position.x) < 24.0, "the echo forms at the shrine")
	for i in 60:
		var back := player().global_position.x > echo.global_position.x + 2.0 and i >= 6
		await hold([&"move_left"] if back else [], 1)
		if deaths > 0:
			break
	var died_at := death_clock
	var grace := roundi(0.5 * Engine.physics_ticks_per_second)
	check(died_at >= 0 and director().kills == 1, "standing on the echo after its grace kills")
	check(died_at >= woke + grace, "no death during the grace (died %d ticks after waking, grace %d)" % [died_at - woke, grace])
	check(died_at <= woke + grace + 1, "death comes right after the grace (died %d ticks after waking)" % [died_at - woke])
	metric("death_ticks_after_wake", died_at - woke)


func test_running_back_into_the_echo_kills() -> void:
	await open(_map("delay=1.0"), "rules_back")
	await _run_to(_x(SHRINE_X) + 120.0)
	var echo := echoes()[0]
	await run_until(func() -> bool: return deaths > 0, 200, [&"move_left"])
	check(deaths == 1, "running back into the echo kills")
	check(director().kills == 1, "the echo killed the player by touch")
	check(echoes().is_empty() and (not is_instance_valid(echo) or echo.is_gone()), "the echo disappears when the player dies")
	await _respawn()
	check(echoes().is_empty(), "no echo after the respawn before the shrine")


func test_ward_ends_the_echo_where_the_player_crossed_it() -> void:
	await open(_map("delay=1.0"), "rules_ward")
	var shrine := _shrine()
	await _run_to(_x(WARD_X))
	check(shrine.phase == EchoShrine.Phase.ENDING, "crossing the ward ends the shrine's echoes")
	var crossed := player().global_position
	await _run_to(_x(WARD_X) + 10.0)
	var echo := echoes()[0]
	await run_until(func() -> bool: return echo.state == Echo.State.DISSOLVING, 120)
	check(echo.state == Echo.State.DISSOLVING, "the echo dissolves")
	check(absf(echo.global_position.x - _x(WARD_X)) < 24.0, "it dissolves at the ward (x %.1f, ward %.1f)" % [echo.global_position.x, _x(WARD_X)])
	check(echo.global_position.distance_to(crossed) < 16.0, "it dissolves where the player crossed the ward")
	check(echo.collision_layer == 0, "a dissolving echo has no body")
	var last := director().tape.last_tick
	await wait(40)
	check(deaths == 0, "a dissolving echo standing on the player does not kill")
	check(echoes().is_empty() and shrine.phase == EchoShrine.Phase.ENDED, "the section is over")
	check(director().tape.last_tick == last, "nothing is recorded after the section ends")


func test_the_next_shrine_lets_the_last_echo_reach_its_ward() -> void:
	await open(_map("delay=1.0", {WARD_X + 3: "E"}), "rules_chain")
	var first := _shrine()
	var second := shrines()[1]
	await _run_to(_x(WARD_X + 3) + 10.0)
	check(first.phase == EchoShrine.Phase.ENDING and second.phase == EchoShrine.Phase.AWAKE,
			"the ward ended the first section and the next shrine woke")
	var old: Echo = null
	for echo in echoes():
		if echo.shrine == first:
			old = echo
	if not check(old != null, "the first echo is still walking to the ward"):
		return
	var thread := director().thread_points()
	var to_player := player().global_position + Vector2(0.0, EchoDirector.THREAD_HEIGHT)
	check(thread.size() > 2 and thread[thread.size() - 1].distance_to(to_player) < 20.0,
			"the thread still runs to the player while the last echo walks to its ward")
	var dissolved: Array[Vector2] = []
	var tracked := [old]
	await run_until(func() -> bool:
		if is_instance_valid(tracked[0]) and tracked[0].state == Echo.State.DISSOLVING and dissolved.is_empty():
			dissolved.append(tracked[0].global_position)
		return first.phase == EchoShrine.Phase.ENDED, 120, [&"move_right"])
	check(first.phase == EchoShrine.Phase.ENDED, "the first echo finished while the next section records")
	check(dissolved.size() == 1 and absf(dissolved[0].x - _x(WARD_X)) < 24.0, "it dissolved at its ward (%s)" % [dissolved])
	check(deaths == 0 and echoes().size() == 1 and echoes()[0].shrine == second, "only the next echo is left")


func test_checkpoint_can_end_the_echo() -> void:
	await open(_map("delay=1.0 end_at_checkpoint=true"), "rules_checkpoint_end")
	var shrine := _shrine()
	await _run_to(_x(INSIDE_X) + 30.0)
	check(shrine.phase == EchoShrine.Phase.ENDING, "the first checkpoint after waking ends the echoes")
	var echo := echoes()[0]
	await run_until(func() -> bool: return echo.state == Echo.State.DISSOLVING, 120, [&"move_right"])
	check(absf(echo.global_position.x - _x(INSIDE_X)) < 40.0, "it dissolves at the checkpoint (x %.1f)" % echo.global_position.x)
	await run_until(func() -> bool: return echoes().is_empty(), 60, [&"move_right"])
	check(echoes().is_empty() and shrine.phase == EchoShrine.Phase.ENDED, "the section is over")
	await _die_and_respawn()
	check(echoes().is_empty() and shrine.phase == EchoShrine.Phase.ENDED, "a respawn at the ending checkpoint keeps it over")


func test_respawn_before_the_shrine_puts_it_to_sleep() -> void:
	await open(_map("delay=1.0"), "rules_before")
	var shrine := _shrine()
	await _run_to(_x(SHRINE_X) + 100.0)
	check(shrine.phase == EchoShrine.Phase.AWAKE, "the shrine woke")
	var first_wake := shrine.start_tick
	await _die_and_respawn()
	check(absf(player().global_position.x - _x(5)) < 4.0, "the player respawned at the checkpoint before the shrine")
	check(echoes().is_empty(), "no echo after a respawn before the shrine")
	check(shrine.phase == EchoShrine.Phase.ARMED, "the shrine is armed again")
	await wait(90)
	check(deaths == 1 and echoes().is_empty(), "the echo stays asleep while the player waits")
	await _run_to(_x(SHRINE_X) + 20.0)
	check(shrine.phase == EchoShrine.Phase.AWAKE and shrine.start_tick > first_wake, "passing the shrine again wakes it again")


func test_respawn_inside_wakes_at_the_checkpoint_after_grace() -> void:
	await open(_map("delay=1.0 respawn_grace=0.75 grace=0.5"), "rules_inside")
	var shrine := _shrine()
	await _run_to(_x(INSIDE_X) + 200.0)
	var last_spot := player().global_position
	await _die_and_respawn()
	var made := director()
	var back := made.clock
	var at := player().global_position
	check(absf(at.x - _x(INSIDE_X)) < 4.0, "the player respawned at the checkpoint inside the section")
	check(shrine.phase == EchoShrine.Phase.AWAKE and shrine.start_tick == back, "the section is awake again from the respawn")
	check(made.tape.oldest() == back, "the tape starts at the respawn, the teleport is not on it")
	var appear := roundi(0.75 * Engine.physics_ticks_per_second)
	var shown_at := -1
	var first_spot := Vector2.INF
	var deadly_at := -1
	var ahead := false
	var furthest := at.x
	for i in 200:
		await hold([&"move_right"] if i >= 20 else [], 1)
		if deaths > 1:
			break
		furthest = maxf(furthest, player().global_position.x)
		for echo in echoes():
			if shown_at < 0 and echo.state != Echo.State.HIDDEN:
				shown_at = made.clock
				first_spot = echo.global_position
			if deadly_at < 0 and echo.is_deadly():
				deadly_at = made.clock
			ahead = ahead or (echo.state != Echo.State.HIDDEN and echo.global_position.x > furthest + 0.5)
	check(deaths == 1, "the player got away")
	check(shown_at - back == appear, "the echo forms %d ticks after the respawn (expected %d)" % [shown_at - back, appear])
	check(first_spot.distance_to(at) < 1.0, "it forms at the checkpoint (%s, checkpoint %s)" % [first_spot, at])
	check(deadly_at - shown_at == roundi(0.5 * Engine.physics_ticks_per_second), "it gets the normal grace after forming")
	check(not ahead, "the echo never goes where the player has not been since the respawn (died at %s)" % last_spot)
	check(compared > 60 and worst_error < 0.001, "after the respawn it is exactly delay ticks behind (%d ticks, %.3f px)" % [compared, worst_error])


func test_respawn_after_the_ward_keeps_it_over() -> void:
	await open(_map("delay=1.0"), "rules_after")
	var shrine := _shrine()
	await _run_to(_x(AFTER_X) + 30.0)
	await wait(1)
	await _run_to(_x(AFTER_X) + 120.0)
	check(shrine.phase != EchoShrine.Phase.AWAKE, "the section ended at the ward")
	await _die_and_respawn()
	check(absf(player().global_position.x - _x(AFTER_X)) < 4.0, "the player respawned after the ward")
	check(shrine.phase == EchoShrine.Phase.ENDED and echoes().is_empty(), "the section stays over")


func test_teleport_is_not_replayed() -> void:
	await open(_map("delay=1.0"), "rules_teleport")
	await _run_to(_x(INSIDE_X) + 150.0)
	var last_spot := player().global_position
	await _die_and_respawn()
	var made := director()
	var back := made.clock
	check(not made.tape.has(back - 1), "nothing before the respawn is left on the tape")
	var jumped := false
	var previous := Vector2.INF
	for i in 150:
		await hold([&"move_right"], 1)
		for echo in echoes():
			if echo.state == Echo.State.HIDDEN:
				continue
			if previous != Vector2.INF and echo.global_position.distance_to(previous) > EchoTape.JUMP:
				jumped = true
			previous = echo.global_position
			check(echo.tick >= back, "the echo shows a tick from before the respawn")
	check(not jumped, "the echo never jumps from the death spot %s to the checkpoint" % last_spot)


func test_several_echoes_keep_their_own_delay() -> void:
	await open(_map("delay=0.5 count=3 spacing=0.4"), "rules_several")
	await _run_to(_x(SHRINE_X) + 20.0)
	if not check(echoes().size() == 3, "three echoes woke"):
		return
	var delays: Array[int] = []
	for echo in echoes():
		delays.append(echo.delay_ticks)
	check(delays == [30, 54, 78], "delays are 30, 54 and 78 ticks (got %s)" % [delays])
	var spread := 0.0
	for i in 200:
		await hold([&"move_right", &"move_up"] if i % 50 > 40 else [&"move_right"], 1)
		var all := echoes()
		if all.size() == 3 and all[2].is_deadly():
			spread = maxf(spread, all[0].global_position.x - all[2].global_position.x)
	check(compared > 300 and worst_error < 0.001, "each echo is exactly its delay behind (%d samples, %.3f px)" % [compared, worst_error])
	check(spread > 150.0, "the echoes walk apart along the path (%.0f px)" % spread)


func test_an_area_feels_the_echo_where_the_player_stood() -> void:
	await open(_map("delay=1.0"), "rules_area")
	var plate := Area2D.new()
	plate.collision_layer = 0
	plate.collision_mask = 8
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12.0, 5.0)
	shape.shape = box
	plate.add_child(shape)
	level.add_child(plate)
	await _run_to(_x(20))
	plate.global_position = Vector2(player().global_position.x, FLOOR_Y)
	var spot := player().global_position
	var saw_player := false
	for i in 30:
		await hold([], 1)
		saw_player = saw_player or not plate.get_overlapping_bodies().is_empty()
	var felt: Array[Node] = []
	await run_until(func() -> bool:
		for body in plate.get_overlapping_bodies():
			if not felt.has(body):
				felt.append(body)
		return deaths > 0, 100, [&"move_right"])
	check(not saw_player, "the plate does not feel the player on the Player layer")
	check(felt.size() == 1 and felt[0] is Echo, "the plate felt the echo standing where the player stood %s" % spot)
	if felt.size() == 1:
		check(felt[0].is_in_group(&"echo") and felt[0].is_in_group(&"enemies") and not felt[0].is_in_group(&"Enemies"),
				"the echo is in the echo and enemies groups, not in Enemies")
	plate.queue_free()


func test_a_pressure_plate_is_held_by_the_echo() -> void:
	await open(_map("delay=1.0"), "rules_plate")
	var plate: SwitchPlate = load("res://nodes/environment/world/switch/SwitchPlate.tscn").instantiate()
	plate.channel = "echo_plate"
	plate.by_player = false
	plate.cable = false
	level.add_child(plate)
	await _run_to(_x(20))
	plate.global_position = Vector2(player().global_position.x, FLOOR_Y + 3.0)
	var by_player := false
	for i in 30:
		await hold([], 1)
		by_player = by_player or plate.is_on()
	var held := 0
	var away := 0.0
	for i in 100:
		await hold([&"move_right"], 1)
		if plate.is_on():
			held += 1
			away = maxf(away, player().global_position.x - plate.global_position.x)
	check(not by_player, "a plate that ignores the player stays up under the player")
	check(held >= 25, "the echo holds the plate about as long as the player stood there (%d ticks)" % held)
	check(away > 100.0, "the player is far away while the echo holds it (%.0f px)" % away)
	plate.queue_free()


func test_still_zone_stops_the_echoes() -> void:
	await open(_map("delay=1.0"), "rules_still")
	var still := EchoStill.new()
	still.size = Vector2(48.0, 64.0)
	still.position = Vector2(_x(25) - 24.0, -80.0)
	level.add_child(still)
	await _run_to(_x(25))
	var made := director()
	var frozen_clock := made.clock
	var echo := echoes()[0]
	var frozen_at := echo.global_position
	await wait(150)
	check(deaths == 0, "waiting longer than the delay inside a still zone is safe")
	check(made.paused and made.clock - frozen_clock <= 1, "the echo clock stops in the zone (%d -> %d)" % [frozen_clock, made.clock])
	check(echo.global_position.distance_to(frozen_at) < 8.0, "the echo stops where it was")
	await _run_to(_x(45))
	check(not made.paused and deaths == 0, "the clock runs again after the zone")
	check(compared > 100 and worst_error < 0.001, "the delay is the same after the zone (%.3f px)" % worst_error)


func test_shrine_only_animates_while_armed() -> void:
	await open(_map("delay=1.0"), "rules_pulse")
	var shrine := _shrine()
	check(shrine.is_processing(), "an armed shrine pulses")
	await run_until(func() -> bool: return shrine.phase == EchoShrine.Phase.AWAKE, 200, [&"move_right"])
	check(not shrine.is_processing(), "an awake shrine does not run per frame")


func test_markers_only_redraw_while_an_echo_lives() -> void:
	await open(_map("delay=1.0"), "rules_markers")
	var overlay := director().get_node("Overlay")
	check(not overlay.is_processing(), "no redraw before an echo exists")
	await run_until(func() -> bool: return not echoes().is_empty(), 200, [&"move_right"])
	check(overlay.is_processing(), "redraws while an echo exists")
	await _run_to(_x(WARD_X) + 10.0)
	await run_until(func() -> bool: return echoes().is_empty(), 600)
	await wait(0.2)
	check(echoes().is_empty() and not overlay.is_processing(), "stops redrawing once the echoes are gone")


func test_a_freed_ward_does_not_break_the_section() -> void:
	await open(_map("delay=1.0"), "rules_freed_ward")
	var shrine := _shrine()
	wards()[0].free()
	await run_until(func() -> bool: return shrine.phase == EchoShrine.Phase.AWAKE, 200, [&"move_right"])
	await _run_to(_x(WARD_X) + 10.0)
	check(shrine.phase == EchoShrine.Phase.AWAKE and deaths == 0, "the section runs on without the ward")
