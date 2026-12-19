extends EchoTest
## Plays the rooms of tests/fixtures/echo_demo.txt by script.

const DEMO := "res://tests/fixtures/echo_demo.tscn"
const FLOOR_1 := 176.0
const LEDGE_TOP := 128.0
const LEDGE_RIGHT := 480.0
const WALL := 528.0
const CORRIDOR_LEFT := 144.0
const ROOM_2 := Vector2(200.0, 365.0)
const RIM_LEFT := 320.0
const RIM_RIGHT := 544.0
const ROOM_3 := Vector2(712.0, 365.0)
const PLATE := Vector2(840.0, 368.0)
const GATE_X := 1000.0
const AFTER := "res://levels/level01/Level01.tscn"


func _shrine_at(cell_x: int) -> EchoShrine:
	for shrine in shrines():
		if floori(shrine.global_position.x / TILE_SIZE) == cell_x:
			return shrine
	return null


func _ward_at(cell_x: int) -> EchoWard:
	for ward in wards():
		if floori(ward.global_position.x / TILE_SIZE) == cell_x:
			return ward
	return null


func _respawn() -> void:
	await run_until(func() -> bool: return not player().is_dead and director().is_live(), 240)
	await wait(1)


func _teleport(to: Vector2) -> void:
	var body := player()
	body.global_position = to
	body.velocity = Vector2.ZERO
	body.reset_physics_interpolation()
	await wait(20)


func _to_the_dead_end() -> void:
	var body := player()
	await run_until(func() -> bool: return body.global_position.x >= WALL - 10.0 and body.is_on_floor() or player().is_dead,
			300, [&"move_right"])


func _bridge() -> DestructiblePlatform:
	for node in level.find_children("*", "DestructiblePlatform", true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func _live_echoes() -> int:
	var live := 0
	for echo in echoes():
		if echo.is_deadly():
			live += 1
	return live


func test_room_one_going_straight_back_meets_the_echo() -> void:
	await open_scene(DEMO)
	var shrine := _shrine_at(6)
	await _to_the_dead_end()
	check(shrine.phase == EchoShrine.Phase.AWAKE and echoes().size() == 1, "the first shrine woke one echo")
	await run_until(func() -> bool: return deaths > 0, 200, [&"move_left"])
	check(deaths == 1 and director().kills == 1, "turning back at the dead end runs into the echo")
	check(death_spot.x > CORRIDOR_LEFT and death_spot.x < WALL and death_spot.y > FLOOR_1 - 8.0,
			"it meets the echo in the corridor or the turnaround (%s)" % death_spot)
	await _respawn()
	check(absf(player().global_position.x - 72.0) < 4.0, "the player is back at the start")
	check(shrine.phase == EchoShrine.Phase.ARMED and echoes().is_empty(), "the shrine is asleep again")
	check(_bridge() != null and _bridge().destruction_time == 3.0, "the bridge is back")


func test_room_one_waiting_on_the_ledge_lets_the_echo_pass() -> void:
	await open_scene(DEMO)
	var body := player()
	var shrine := _shrine_at(6)
	var ward := _ward_at(10)
	check(_bridge() != null, "the shaft ends on a bridge")
	await _to_the_dead_end()
	await run_until(func() -> bool: return body.is_on_floor() and body.global_position.y < LEDGE_TOP + 2.0, 90,
			[&"move_left", &"move_up"])
	check(body.global_position.y < LEDGE_TOP + 2.0, "the player is up on the ledge (%s)" % body.global_position)
	var echo := echoes()[0]
	var beneath := [false]
	var waited := await run_until(func() -> bool:
		if absf(echo.global_position.x - body.global_position.x) < 8.0 and echo.global_position.y > body.global_position.y + 40.0:
			beneath[0] = true
		return echo.global_position.x > LEDGE_RIGHT + 8.0 and echo.global_position.y > FLOOR_1 - 8.0 or deaths > 0, 200, [])
	check(beneath[0], "the echo walked beneath the player")
	check(waited > 0 and waited < roundi(shrine.delay * Engine.physics_ticks_per_second),
			"the wait (%d ticks) is shorter than the delay" % waited)
	metric("ledge_wait_ticks", waited)
	var swapped := [false]
	await run_until(func() -> bool:
		if body.is_on_floor() and body.global_position.y > FLOOR_1 - 8.0 and echo.global_position.x > body.global_position.x + 40.0:
			swapped[0] = true
		return body.global_position.y > 300.0 or deaths > 0, 300, [&"move_left"])
	check(deaths == 0, "dropping behind the echo is safe (died at %s)" % death_spot)
	check(swapped[0], "the player went back left with the echo behind, to the right")
	check(_bridge() == null, "the bridge has fallen and the player took the drop")
	await run_until(func() -> bool: return body.global_position.x >= ROOM_2.x and body.is_on_floor() or deaths > 0, 200,
			[&"move_right"])
	check(shrine.phase == EchoShrine.Phase.ENDING, "the ward at the bottom ends the first section")
	var dissolved: Array[Vector2] = []
	var tracked := [echo]
	await run_until(func() -> bool:
		if is_instance_valid(tracked[0]) and tracked[0].state == Echo.State.DISSOLVING and dissolved.is_empty():
			dissolved.append(tracked[0].global_position)
		return shrine.phase == EchoShrine.Phase.ENDED or deaths > 0, 200, [])
	check(deaths == 0 and shrine.phase == EchoShrine.Phase.ENDED, "the first echo followed down the drop and is gone")
	check(dissolved.size() == 1 and absf(dissolved[0].x - ward.global_position.x) < 24.0,
			"it dissolved at the ward (%s, ward %s)" % [dissolved, ward.global_position])


func test_room_one_standing_on_the_bridge_does_not_work() -> void:
	await open_scene(DEMO)
	var body := player()
	await run_until(func() -> bool: return body.is_on_floor() and body.global_position.y > FLOOR_1 - 8.0, 200, [&"move_right"])
	check(body.global_position.x < CORRIDOR_LEFT, "the player landed on the bridge (%s)" % body.global_position)
	await run_until(func() -> bool: return deaths > 0 or body.global_position.y > 250.0, 300, [])
	check(deaths == 1 and director().kills == 1, "the echo lands on a player waiting for the bridge to fall")
	check(death_spot.y < FLOOR_1, "the player died on the bridge, before it fell (%s)" % death_spot)


func test_room_two_the_echo_swings_after_you() -> void:
	await open_scene(DEMO)
	var body := player()
	await _teleport(ROOM_2)
	var shrine := _shrine_at(14)
	var rope := level.get_node("Ropes/Rope") as Rope
	var roped := [0, 0]
	var watch := func(done: Callable) -> Callable:
		return func() -> bool:
			if body.is_attached_to_rope:
				roped[0] += 1
			for echo in echoes():
				if echo.get_node("Line").visible and echo.is_deadly():
					roped[1] += 1
			return done.call()
	await run_until(watch.call(func() -> bool: return body.global_position.x >= RIM_LEFT - 6.0), 200, [&"move_right"])
	check(shrine.phase == EchoShrine.Phase.AWAKE, "the rope room's shrine woke")
	await run_until(watch.call(func() -> bool: return rope.is_in_reach(body)), 40, [&"move_right", &"move_up"])
	await between_ticks()
	await run_until(watch.call(func() -> bool: return body.is_attached_to_rope), 20, [&"move_right", &"attach_rope"])
	await run_until(watch.call(func() -> bool: return false), 2, [&"move_right"])
	await between_ticks()
	await run_until(watch.call(func() -> bool: return not body.is_attached_to_rope), 10, [&"jump_off_rope"])
	await run_until(watch.call(func() -> bool: return body.is_on_floor() or deaths > 0), 200, [&"move_right"])
	check(deaths == 0 and body.global_position.x > RIM_RIGHT, "the rope carried the player over the spikes (%s)" % body.global_position)
	await run_until(watch.call(func() -> bool: return shrine.phase == EchoShrine.Phase.ENDING or deaths > 0), 200, [&"move_right"])
	await run_until(watch.call(func() -> bool: return shrine.phase == EchoShrine.Phase.ENDED or deaths > 0), 200, [&"move_right"])
	check(deaths == 0 and shrine.phase == EchoShrine.Phase.ENDED, "the echo crossed after the player and ended at the ward")
	check(roped[0] > 0 and roped[1] >= roped[0], "the echo hung on its rope line as long as the player did (%d, %d ticks)" % roped)
	check(compared > 100 and worst_error < 0.001, "the echo stayed exactly behind (%d ticks, %.3f px)" % [compared, worst_error])


func test_room_two_a_plain_jump_falls_short() -> void:
	await open_scene(DEMO)
	var body := player()
	await _teleport(ROOM_2)
	await run_until(func() -> bool: return body.global_position.x >= RIM_LEFT + 5.0, 200, [&"move_right"])
	await between_ticks()
	await run_until(func() -> bool: return body.is_on_floor() or deaths > 0, 200, [&"move_right", &"move_up"])
	check(deaths == 1 and death_spot.x < RIM_RIGHT, "a running jump from the rim lands in the spikes (%s)" % death_spot)
	check(director().kills == 0, "the spikes killed, not the echo")


func test_room_three_two_echoes_hold_the_plate() -> void:
	await open_scene(DEMO)
	var body := player()
	await _teleport(ROOM_3)
	var shrine := _shrine_at(46)
	var plate := Area2D.new()
	plate.collision_layer = 0
	plate.collision_mask = 8
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12.0, 5.0)
	shape.shape = box
	plate.add_child(shape)
	level.add_child(plate)
	plate.global_position = PLATE - Vector2(0.0, box.size.y / 2.0)
	await run_until(func() -> bool: return body.global_position.x >= PLATE.x - 6.0, 200, [&"move_right"])
	await wait(36)
	check(shrine.phase == EchoShrine.Phase.AWAKE and echoes().size() == 2, "the shrine woke two echoes")
	GameManager.session = RunSession.new(RunSession.Mode.FULL_RUN, PackedStringArray([DEMO, AFTER]))
	var both := [0, 0.0]
	var held_at_gate := [false]
	var made := director()
	var finish_clock := [-1]
	await run_until(func() -> bool:
		if _live_echoes() == 2:
			both[0] += 1
			both[1] = maxf(both[1], absf(echoes()[0].global_position.x - echoes()[1].global_position.x))
		if body.global_position.x >= GATE_X and body.global_position.x < GATE_X + 16.0:
			for found in plate.get_overlapping_bodies():
				if found is Echo:
					held_at_gate[0] = true
		if not body.visible and finish_clock[0] < 0:
			finish_clock[0] = made.clock
		return not body.visible or deaths > 0, 400, [&"move_right"])
	await release_inputs()
	await physics_frames(2)
	check(is_instance_valid(made) and made.clock == finish_clock[0], "the echo clock stops when the level is done")
	check(held_at_gate[0], "an echo stood on the plate while the player was at the gate %.0f px away" % (GATE_X - PLATE.x))
	check(both[0] > 30 and both[1] > 100.0, "both echoes were deadly at once (%d ticks, up to %.0f px apart)" % both)
	check(compared > 100 and worst_error < 0.001, "each echo stayed exactly its delay behind (%d, %.3f px)" % [compared, worst_error])
	check(finish_clock[0] >= 0 and not echoes().is_empty(), "the player reached the end with echoes awake behind")
	await physics_frames(5)
	check(deaths == 0, "the echoes did not kill a player who finished")
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == AFTER, "the finish went on to the next level")
	await physics_frames(5)
