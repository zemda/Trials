extends HoundTest
## Each room of the switch demo played with the real input actions against the real enemies, three times.

const LEVEL := "res://tests/fixtures/switch_demo.tscn"
const RUNS := 3
const FLOOR_Y := -48.0

var deaths := 0
var trace := false


## Shoots right after the hook's states have run, where a click would shoot.
class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func _count_death() -> void:
	deaths += 1


func _begin(col: int) -> void:
	level = await load_level(LEVEL)
	deaths = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	if col >= 0:
		calm_player()
		GameManager.place_player_in_level(Vector2(col * 16 + 8, FLOOR_Y - 4.0), true)
	var manager: PathfinderManager = level.get_node("Pathfinder")
	for i in 3600:
		var all_ready := true
		for enemy in get_tree().get_nodes_in_group("Enemies"):
			if enemy is Enemy and not manager.is_ready_for(enemy):
				all_ready = false
		if all_ready:
			break
		await get_tree().physics_frame
	await physics_frames(10)


func _end() -> void:
	await release_inputs()
	if player().player_death.is_connected(_count_death):
		player().player_death.disconnect(_count_death)


func _barrier(channel: StringName) -> SwitchBarrier:
	for node in get_tree().get_nodes_in_group("switch_driven"):
		if node is SwitchBarrier and node.channel == channel:
			return node
	return null


func _trigger(channel: StringName) -> Node:
	for node in get_tree().get_nodes_in_group("switch_triggers"):
		if node.channel == channel:
			return node
	return null


func _x() -> float:
	return player().global_position.x


## Holds the direction until the player passes x, then lets go and waits for the player to stop.
func _walk_to(x: float, limit := 600) -> void:
	var action := &"move_right" if x > _x() else &"move_left"
	var sign_ := 1.0 if x > _x() else -1.0
	await between_ticks()
	press(action)
	for i in limit:
		await get_tree().physics_frame
		if (_x() - x) * sign_ >= 0.0:
			break
	release(action)
	await physics_frames(20)


func _jump(hold_ticks := 20) -> void:
	await between_ticks()
	press(&"move_up")
	await physics_frames(hold_ticks)
	release(&"move_up")


## Waits for done() for at most the given ticks; the tick count, or -1.
func _until(done: Callable, ticks: int) -> int:
	for i in ticks:
		if done.call():
			return i
		await get_tree().physics_frame
	return -1


func _report(room: String, runs: Array) -> void:
	for i in runs.size():
		metric("%s_run%d" % [room, i], runs[i])


func _kennel(walk_through := true) -> Dictionary:
	await _begin(-1)
	var gate := _barrier(&"hound")
	var plate: SwitchPlate = _trigger(&"hound")
	var hound: Hound = get_tree().get_first_node_in_group(Hound.GROUP)
	var result := {"opened": -1, "through": false, "deaths": 0, "held_by_hound": false, "before_crossing": false}
	await between_ticks()
	press(&"move_right")
	await _until(func() -> bool: return _x() >= 92.0, 240)
	await _jump()
	await _until(func() -> bool: return player().is_on_floor() and _x() > 180.0, 120)
	result.before_crossing = gate.is_open() or plate.is_on()
	await _until(func() -> bool: return _x() >= 292.0, 240)
	await _jump()
	await _until(func() -> bool: return _x() >= 470.0, 240)
	release(&"move_right")
	result.opened = await _until(func() -> bool: return gate.is_open(), 600)
	result.held_by_hound = plate.is_on() and absf(hound.global_position.x - plate.global_position.x) < 10.0
	if not walk_through:
		return result
	await _walk_to(31 * 16 + 40.0, 240)
	result.through = _x() > 31 * 16 + 16.0
	result.deaths = deaths
	await _end()
	return result


func test_the_hound_holds_the_plate_while_the_player_waits_at_the_gate() -> void:
	var runs := []
	for run in RUNS:
		var result := await _kennel()
		runs.append(result)
		check(not result.before_crossing, "run %d: the gate stays shut until the player is across the pit %s" % [run, result])
		check(result.opened >= 0, "run %d: the hound in the pit held the plate and opened the gate %s" % [run, result])
		check(result.held_by_hound, "run %d: it is the hound that holds the plate %s" % [run, result])
		check(result.through and result.deaths == 0, "run %d: the player walks through alive %s" % [run, result])
	_report("kennel", runs)


func test_a_hound_recreated_on_respawn_lets_go_of_the_plate() -> void:
	var result := await _kennel(false)
	check(result.held_by_hound and result.opened >= 0, "the hound holds the plate open %s" % result)
	var old := get_tree().get_first_node_in_group(Hound.GROUP).get_instance_id()
	var plate: SwitchPlate = _trigger(&"hound")
	var gate := _barrier(&"hound")
	var kennel := Vector2(7 * 16 + 8, 32.0)
	player().die()
	var back := await _until(func() -> bool: return not is_instance_id_valid(old) and get_tree().get_first_node_in_group(Hound.GROUP) != null, 300)
	check(back >= 0, "the hound is recreated")
	var hound: Hound = get_tree().get_first_node_in_group(Hound.GROUP)
	var flicker := 0
	for i in 120:
		await get_tree().physics_frame
		if plate.is_on() or gate.is_open() or gate.is_moving():
			flicker += 1
	check(hound != null and hound.global_position.distance_to(kennel) < 48.0, "the new hound starts in the kennel, not on the plate")
	check(flicker == 0 and not plate.is_on() and not gate.is_open(), "the plate lets go and the gate stays shut (%d ticks on)" % flicker)
	metric("respawn", {"recreated_after": back, "flicker": flicker})
	await _end()


func test_the_kennel_does_not_solve_itself() -> void:
	await _begin(-1)
	var gate := _barrier(&"hound")
	var opened := await _until(func() -> bool: return gate.is_open() or gate.is_moving(), ticks_for(8.0))
	check(opened < 0, "the gate stays shut while the player waits at the start (opened at tick %d)" % opened)
	await _end()


func _spitter_room(stand_x: float) -> Dictionary:
	await _begin(33)
	var target: SwitchTarget = _trigger(&"spit")
	var gate := _barrier(&"spit")
	var result := {"hit": -1, "opened": false, "x": 0.0}
	await _walk_to(stand_x)
	result.x = _x()
	result.hit = await _until(func() -> bool: return target.is_on(), ticks_for(6.0))
	await physics_frames(40)
	result.opened = gate.is_open()
	await _end()
	return result


func test_the_spitter_lobs_into_the_target_from_the_right_spot() -> void:
	var runs := []
	for run in RUNS:
		var result := await _spitter_room(728.0)
		runs.append(result)
		check(result.hit >= 0 and result.opened, "run %d: standing in the spot, a lob hits the target and opens the gate %s" % [run, result])
	_report("spitter", runs)


func test_the_spitter_misses_the_target_from_elsewhere() -> void:
	for stand_x in [820.0, 860.0, 952.0]:
		var result := await _spitter_room(stand_x)
		check(result.hit < 0, "standing at %.0f the lobs never reach the target %s" % [stand_x, result])


func _wisp_room(dodge: bool) -> Dictionary:
	await _begin(64)
	var target: SwitchTarget = _trigger(&"wisp")
	var gate := _barrier(&"wisp")
	var wisp: Wisp = get_tree().current_scene.find_children("*", "Wisp", true, false)[0]
	var result := {"hit": -1, "opened": false, "x": 0.0, "knocked": false}
	await _walk_to(target.global_position.x - 24.0)
	result.x = _x()
	await _until(func() -> bool: return wisp.fsm.current_state.state_name == &"HOVER" and wisp.cooldown_left <= 0.0, ticks_for(4.0))
	await _until(func() -> bool: return wisp.aim_locked, ticks_for(4.0))
	if dodge:
		await _jump(24)
	result.hit = await _until(func() -> bool: return target.is_on(), ticks_for(1.0))
	result.knocked = wisp.hit_player
	await physics_frames(40)
	result.opened = gate.is_open()
	await _end()
	return result


func test_a_wisp_dodged_at_the_lock_dashes_into_the_target() -> void:
	var runs := []
	for run in RUNS:
		var result := await _wisp_room(true)
		runs.append(result)
		check(result.hit >= 0 and result.opened and not result.knocked, "run %d: the dodged dash struck the target %s" % [run, result])
	_report("wisp", runs)


func test_a_wisp_that_hits_the_player_stops_short_of_the_target() -> void:
	var result := await _wisp_room(false)
	check(result.knocked and result.hit < 0, "the dash stopped at the player %s" % result)


func test_the_assassin_blast_next_to_the_target_opens_the_gate() -> void:
	var runs := []
	for run in RUNS:
		await _begin(95)
		var target: SwitchTarget = _trigger(&"blast")
		var gate := _barrier(&"blast")
		await _walk_to(93 * 16 + 11 * 16.0)
		await between_ticks()
		press(&"move_right")
		await _jump()
		await _until(func() -> bool: return player().is_on_floor() and _x() > 93 * 16 + 13 * 16.0, 120)
		release(&"move_right")
		var hit := await _until(func() -> bool: return target.is_on(), ticks_for(6.0))
		await physics_frames(40)
		var result := {"hit": hit, "opened": gate.is_open(), "deaths": deaths}
		runs.append(result)
		check(hit >= 0 and result.opened, "run %d: the assassin blew up beside the target %s" % [run, result])
		await _end()
	_report("assassin", runs)


func test_a_hooked_timer_lets_the_player_race_the_bridge() -> void:
	var runs := []
	for run in RUNS:
		await _begin(126)
		var target: SwitchTarget = _trigger(&"race")
		var bridge := _barrier(&"race")
		var hook: Node = player().get_node("GrapplingHook")
		await physics_frames(5)
		hook.fsm.current_state._is_button_held = true
		press(&"grapple")
		var shooter := Shooter.new()
		shooter.target = target.global_position
		hook.add_child(shooter)
		var hooked := await _until(func() -> bool: return target.is_on(), 60)
		release(&"grapple")
		await between_ticks()
		press(&"move_right")
		var crossed := await _until(func() -> bool: return _x() > 150 * 16.0 or player().global_position.y > 40.0, ticks_for(5.0))
		var result := {"hooked": hooked, "crossed": crossed, "x": _x(), "y": player().global_position.y, "bridge_px": bridge.length_px(), "deaths": deaths}
		runs.append(result)
		check(hooked >= 0, "run %d: the hook shot tripped the timed target %s" % [run, result])
		check(crossed >= 0 and _x() > 150 * 16.0 and deaths == 0, "run %d: the player ran over the bridge before it retracted %s" % [run, result])
		await _end()
	_report("race", runs)
