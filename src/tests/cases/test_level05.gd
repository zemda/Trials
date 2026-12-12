extends TrialsTest
## Level 5 has its parts in place and every section can be played with the real input actions.

const LEVEL := "res://levels/level05/Level05.tscn"
const LAUNCHER := "res://levels/level05/level05_launcher.tscn"
const T := 16.0
const START_TO_EXIT_FRAMES := 6000

var level: Node
var deaths := 0


func _count_death() -> void:
	deaths += 1


func _begin() -> void:
	level = await load_level(LEVEL)
	deaths = 0
	player().player_death.connect(_count_death)


func _finish() -> void:
	await release_inputs()
	if player().player_death.is_connected(_count_death):
		player().player_death.disconnect(_count_death)


## The player's origin when standing on a floor whose top is `height` tiles above y = 0.
func _spot(cell_x: float, height: float) -> Vector2:
	return Vector2(cell_x * T, -height * T - 3.0)


func _place(cell_x: float, height: float) -> void:
	player().global_position = _spot(cell_x, height)
	player().velocity = Vector2.ZERO
	await physics_frames(20)


func _sorted_by_x(nodes: Array) -> Array:
	nodes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	return nodes


func _ropes() -> Array:
	return _sorted_by_x(level.get_node("Ropes").get_children().filter(func(n: Node) -> bool: return n is Rope))


func _wisps() -> Array:
	return _sorted_by_x(level.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Wisp))


func _assassins() -> Array:
	return _sorted_by_x(level.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Assasin))


func _checkpoints() -> Array:
	return _sorted_by_x(level.get_node("Checkpoints").get_children())


func _cell_x() -> float:
	return player().global_position.x / T


func _height() -> float:
	return -(player().global_position.y + 3.0) / T


func _standing_on(height: float) -> bool:
	return player().is_on_floor() and absf(_height() - height) < 0.2


func _state(wisp: Wisp) -> StringName:
	return wisp.fsm.current_state.state_name


func _spent(wisp: Wisp) -> bool:
	return _state(wisp) in [&"RECOVER", &"RETURN"]


func _hold(direction: int) -> void:
	if direction > 0:
		release("move_left")
		press("move_right")
	elif direction < 0:
		release("move_right")
		press("move_left")
	else:
		release("move_left")
		release("move_right")


func _jump() -> void:
	press("move_up")
	for i in 5:
		await physics_frames(1)
		if player().velocity.y < 0.0:
			return


func _run_and_jump_at(cell_x: float, max_frames := 400) -> bool:
	_hold(1)
	for i in max_frames:
		if _cell_x() > cell_x:
			await _jump()
			return true
		if deaths > 0:
			return false
		await physics_frames(1)
	return false


## Lets go of up once the jump peaks, as holding it would jump again on landing.
func _release_jump_after_the_peak() -> void:
	if player().velocity.y > 0.0:
		release("move_up")


func _until_landed(height: float, min_cell_x: float, max_frames := 300) -> bool:
	for i in max_frames:
		await physics_frames(1)
		_release_jump_after_the_peak()
		if deaths > 0:
			return false
		if not player()._is_in_knockback and _standing_on(height) and _cell_x() >= min_cell_x:
			return true
	return false


func _until_past(cell_x: float, max_frames := 600) -> bool:
	_hold(1)
	for i in max_frames:
		await physics_frames(1)
		if deaths > 0:
			return false
		if _cell_x() >= cell_x:
			return true
	return false


## Attach reacts to a fresh press, so it is pressed on every other frame near the rope.
func _grab(rope: Rope, max_frames := 200) -> bool:
	for i in max_frames:
		var near := absf(player().global_position.x - rope.global_position.x) < 24.0
		if near and i % 2 == 0:
			press("attach_rope")
		else:
			release("attach_rope")
		await physics_frames(1)
		if rope.is_held():
			release("attach_rope")
			release("move_up")
			return true
		if deaths > 0 or (i > 5 and player().is_on_floor()):
			break
	release("attach_rope")
	return false


func _swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## Pumps with the swing and lets go rising past release_deg, after `turns` reversals and once `wisp` is spent.
func _pump_and_let_go(rope: Rope, turns: int, release_deg: float, wisp: Wisp = null, max_frames := 900) -> bool:
	var turned := 0
	var last_sign := 0
	var previous := INF
	for i in max_frames:
		var velocity_x: float = player().velocity.x
		var moving := 0
		if velocity_x > 5.0:
			moving = 1
		elif velocity_x < -5.0:
			moving = -1
		if moving != 0:
			if last_sign != 0 and moving != last_sign:
				turned += 1
			last_sign = moving
		_hold(moving if moving != 0 else 1)
		var angle := _swing_angle(rope)
		var ready := turned >= turns and (wisp == null or _spent(wisp))
		var below_the_anchor := absf(angle) < 90.0 and absf(previous) < 90.0
		if ready and moving == 1 and below_the_anchor and previous < release_deg and angle >= release_deg:
			press("jump_off_rope")
			_hold(1)
			await physics_frames(1)
			release("jump_off_rope")
			return true
		previous = angle
		await physics_frames(1)
		if deaths > 0:
			return false
	return false


## 1: one Wisp over a flat floor; its dash only pushes the player back.
func _play_section_1() -> Dictionary:
	var wisp: Wisp = _wisps()[0]
	var result := {"dashed": false, "pushed": false}
	_hold(1)
	var jumped := false
	for i in 900:
		await physics_frames(1)
		result.dashed = result.dashed or _state(wisp) == &"DASH"
		result.pushed = result.pushed or wisp.hit_player
		if not jumped and _cell_x() > 35.5:
			press("move_up")
			jumped = true
		_release_jump_after_the_peak()
		if jumped and _standing_on(2) and _cell_x() >= 38.5:
			result.done = true
			return result
		if deaths > 0:
			break
	result.done = false
	return result


## 2: stop when the Wisp aims, let it dash on safe ground, cross the pit while it is spent.
func _play_section_2() -> bool:
	var wisps := _wisps()
	for step in [[wisps[1], 59.5, 68.0], [wisps[2], 87.5, 96.0]]:
		var wisp: Wisp = step[0]
		_hold(1)
		var aimed := false
		for i in 600:
			await physics_frames(1)
			if _state(wisp) == &"AIM":
				aimed = true
				break
			if deaths > 0:
				return false
		if not check(aimed, "section 2: the Wisp at %s noticed the player" % wisp.global_position.round()):
			return false
		_hold(0)
		for i in 300:
			await physics_frames(1)
			if _spent(wisp):
				break
		if not check(_spent(wisp), "section 2: the baited Wisp dashed and is spent"):
			return false
		if not await _run_and_jump_at(step[1]):
			return false
		if not await _until_landed(2, step[2]):
			return false
	if not await _run_and_jump_at(103.5):
		return false
	return await _until_landed(4, 105.0) and await _until_past(111.0)


## 3: jump at the Assassin from the ledge edge; its blast throws the player over the pit.
func _play_section_3(jump_cell := 117.5) -> bool:
	if not await _run_and_jump_at(jump_cell):
		return false
	return await _until_landed(7, 135.0, 400)


## 4: run, jump into the first rope, let go on the first swing forward.
func _play_section_4() -> bool:
	var rope: Rope = _ropes()[0]
	if not await _run_and_jump_at(150.5):
		return false
	if not check(await _grab(rope), "section 4: the player grabs the first rope"):
		return false
	if not await _pump_and_let_go(rope, 0, 15.0):
		return false
	return await _until_landed(6, 167.0) and await _until_past(173.0)


## 5: pump one swing back and forth, fly to the second rope, on to the ledge.
func _play_section_5(turns := 2) -> bool:
	var ropes := _ropes()
	if not await _run_and_jump_at(185.5):
		return false
	if not check(await _grab(ropes[1]), "section 5: the player grabs the first rope"):
		return false
	if not await _pump_and_let_go(ropes[1], turns, 30.0):
		return false
	if not await _grab(ropes[2]):
		return false
	if not await _pump_and_let_go(ropes[2], 0, 15.0):
		return false
	return await _until_landed(6, 210.0)


## 6: jump to the rope from the floor, climb to the top, hop off onto the wall.
func _play_section_6(climb := true) -> bool:
	var rope: Rope = _ropes()[3]
	_hold(1)
	for i in 600:
		await physics_frames(1)
		if player().global_position.x >= rope.global_position.x - 6.0:
			break
	_hold(0)
	await physics_frames(20)
	press("move_up")
	if not check(await _grab(rope, 60), "section 6: the player grabs the rope from the floor"):
		return false
	if climb:
		press("climb_rope_up")
		for i in 120:
			await physics_frames(1)
			if rope.held_length() <= rope.min_held_length() + 0.01:
				break
		release("climb_rope_up")
	else:
		await physics_frames(20)
	_hold(1)
	press("jump_off_rope")
	await physics_frames(1)
	release("jump_off_rope")
	return await _until_landed(13, 230.0, 120) and await _until_past(237.0)


## 7: the section 5 chain, but hang on the second rope until the Wisp has dashed.
func _play_section_7(wait_for_the_wisp := true) -> bool:
	var ropes := _ropes()
	var wisp: Wisp = _wisps()[3]
	if not await _run_and_jump_at(245.5):
		return false
	if not check(await _grab(ropes[4]), "section 7: the player grabs the first rope"):
		return false
	if not await _pump_and_let_go(ropes[4], 2, 30.0):
		return false
	if not await _grab(ropes[5]):
		return false
	if not await _pump_and_let_go(ropes[5], 0, 15.0, wisp if wait_for_the_wisp else null):
		return false
	return await _until_landed(13, 270.0) and await _until_past(286.0)


## 8: jump at the Assassin, catch the rope at the top of the throw, swing to the exit ledge.
func _play_section_8(jump_cell := 292.0) -> bool:
	var rope: Rope = _ropes()[6]
	if not await _run_and_jump_at(jump_cell):
		return false
	if not check(await _grab(rope), "section 8: the throw carries the player to the rope (jump at %.1f)" % jump_cell):
		return false
	if not await _pump_and_let_go(rope, 0, 25.0):
		return false
	return await _until_landed(18, 317.0)


## The exit's handlers are cut off: the end screen opens a web page and breaks the shared player.
func _walk_into_the_exit() -> bool:
	var exit: Area2D = level.get_node("LevelDoneArea")
	for connection in exit.body_entered.get_connections():
		exit.body_entered.disconnect(connection.callable)
	var reached := [false]
	exit.body_entered.connect(func(body: Node2D) -> void: reached[0] = reached[0] or body == player())
	_hold(1)
	for i in 300:
		await physics_frames(1)
		if reached[0]:
			return true
	return false


func test_structure() -> void:
	await _begin()
	check(level is LevelManager, "the root is a LevelManager")
	check(level.level_name == "Level 05", "level name (got '%s')" % level.level_name)
	check(level.next_level_path == "", "Level 5 is the last level (next_level_path is empty)")
	check(level.get_node_or_null("PlayerStartPoint") != null, "has a start point")
	var exit: Node = level.get_node_or_null("LevelDoneArea")
	check(exit != null and exit.is_final_level, "has an exit marked final")
	check(_checkpoints().size() == 4, "4 checkpoints (got %d)" % _checkpoints().size())
	check(_wisps().size() == 4, "4 Wisps (got %d)" % _wisps().size())
	check(level.get_node("Spikes").get_child_count() > 0, "has spikes")
	var ropes := _ropes()
	check(ropes.size() == 7, "7 ropes (got %d)" % ropes.size())
	for rope: Rope in ropes:
		check(rope.segment_count == 10, "%s has 10 segments" % rope.name)
	var assassins := _assassins()
	check(assassins.size() == 2, "2 Assassins (got %d)" % assassins.size())
	for assassin: Assasin in assassins:
		check(assassin.stay_in_place, "%s stays in place" % assassin.name)

	var spots: Array[Vector2] = [level.get_node("PlayerStartPoint").global_position]
	for checkpoint: Node2D in _checkpoints():
		spots.append(checkpoint.global_position)
	for wisp: Wisp in _wisps():
		for spot in spots:
			check(wisp.home.distance_to(spot + Vector2(0, -14)) > wisp.sight_range,
					"the Wisp at %s cannot see the respawn point %s" % [wisp.home.round(), spot.round()])
	await _finish()


func test_dying_respawns_at_the_last_checkpoint() -> void:
	await _begin()
	var checkpoint: Node2D = _checkpoints()[1]
	player().global_position = checkpoint.global_position
	await physics_frames(60)
	player().global_position = Vector2(checkpoint.global_position.x + 300.0, level.respawn_height + 50.0)
	await physics_frames(120)
	check(deaths == 1, "falling out of the level is one death (got %d)" % deaths)
	check(player().global_position.distance_to(checkpoint.global_position) < 24.0,
			"the player is back at the second checkpoint (at %s)" % player().global_position.round())
	var wisps_after := _wisps().size()
	check(wisps_after == 4, "the Wisps are back after the respawn (%d)" % wisps_after)
	await _finish()


func test_section_1_meet_the_wisp() -> void:
	await _begin()
	var result := await _play_section_1()
	check(result.dashed and result.pushed, "the Wisp dashed and hit the player (dashed %s, hit %s)" % [result.dashed, result.pushed])
	check(result.done, "the player walks on to the step at the end of section 1")
	check(deaths == 0, "no deaths in section 1 (%d)" % deaths)
	await _finish()


func test_section_2_bait_the_wisps() -> void:
	await _begin()
	await _place(40.0, 2)
	check(await _play_section_2(), "section 2: both pits crossed, the player is past the first checkpoint (at %.1f, %.1f)" % [_cell_x(), _height()])
	check(deaths == 0, "no deaths in section 2 (%d)" % deaths)
	await _finish()


func test_section_2_rushing_the_wisp_is_deadly() -> void:
	await _begin()
	await _place(50.0, 2)
	await _run_and_jump_at(59.5)
	for i in 120:
		await physics_frames(1)
		if deaths > 0:
			break
	check(deaths == 1, "jumping the first pit while the Wisp aims ends in the spikes")
	await _finish()


func test_section_3_assassin_launch() -> void:
	for jump_cell in [116.5, 117.5, 117.9]:
		await _begin()
		await _place(110.5, 4)
		check(await _play_section_3(jump_cell), "jumping at the Assassin from cell %.1f lands on the far ledge (at %.1f, %.1f)" % [jump_cell, _cell_x(), _height()])
		check(deaths == 0, "no deaths in section 3 (jump at %.1f)" % jump_cell)
		metric("landing_cell_jump_%.1f" % jump_cell, snappedf(_cell_x(), 0.1))
		await _finish()


func test_section_3_coyote_jump_past_the_edge() -> void:
	for jump_cell in [118.6, 118.9]:
		await _begin()
		await _place(110.5, 4)
		_hold(1)
		for i in 300:
			await physics_frames(1)
			if _cell_x() > jump_cell:
				break
		check(not player().is_on_floor(), "the player has run off the ledge (at %.2f)" % _cell_x())
		await _jump()
		check(await _until_landed(7, 135.0, 400), "a late jump from cell %.1f still reaches the far ledge (at %.1f, %.1f)" % [jump_cell, _cell_x(), _height()])
		check(deaths == 0, "no deaths in section 3 (late jump at %.1f)" % jump_cell)
		await _finish()


func test_section_3_walking_off_the_ledge_is_deadly() -> void:
	await _begin()
	await _place(110.5, 4)
	_hold(1)
	for i in 300:
		await physics_frames(1)
		if deaths > 0:
			break
	check(deaths == 1, "walking off the ledge without jumping ends in the spikes")
	await _finish()


func test_section_4_first_rope() -> void:
	await _begin()
	await _place(146.0, 7)
	check(await _play_section_4(), "section 4: the rope carries the player over the ditch to the second checkpoint")
	check(deaths == 0, "no deaths in section 4 (%d)" % deaths)
	await _finish()


func test_section_5_rope_chain() -> void:
	await _begin()
	await _place(172.5, 6)
	check(await _play_section_5(), "section 5: rope, rope, ledge (at %.1f, %.1f)" % [_cell_x(), _height()])
	check(deaths == 0, "no deaths in section 5 (%d)" % deaths)
	await _finish()


func test_section_5_needs_a_pumped_swing() -> void:
	await _begin()
	await _place(172.5, 6)
	var ropes := _ropes()
	await _run_and_jump_at(185.5)
	await _grab(ropes[1])
	await _pump_and_let_go(ropes[1], 0, 30.0)
	check(not await _grab(ropes[2]), "letting go on the first swing does not reach the second rope")
	await _finish()


func test_section_6_climb() -> void:
	await _begin()
	await _place(222.0, 6)
	check(await _play_section_6(), "section 6: climbing the rope gets the player onto the wall (at %.1f, %.1f)" % [_cell_x(), _height()])
	check(deaths == 0, "no deaths in section 6 (%d)" % deaths)
	await _finish()

	await _begin()
	await _place(222.0, 6)
	await _play_section_6(false)
	check(_height() < 12.0, "hanging without climbing and hopping off does not reach the wall top (at %.1f, %.1f)" % [_cell_x(), _height()])
	await _finish()


func test_section_7_wait_out_the_wisp_on_the_rope() -> void:
	await _begin()
	await _place(236.5, 13)
	check(await _play_section_7(), "section 7: rope, rope after the Wisp's dash, ledge, fourth checkpoint (at %.1f, %.1f)" % [_cell_x(), _height()])
	check(deaths == 0, "no deaths in section 7 (%d)" % deaths)
	await _finish()


func test_section_8_finale() -> void:
	for jump_cell in [291.0, 292.0]:
		await _begin()
		await _place(285.5, 13)
		check(await _play_section_8(jump_cell), "section 8: blast, rope, exit ledge (jump at %.1f, at %.1f, %.1f)" % [jump_cell, _cell_x(), _height()])
		check(deaths == 0, "no deaths in section 8 (jump at %.1f)" % jump_cell)
		await _finish()


func test_launcher_opens_level_5_without_recording_times() -> void:
	var launcher: Node = load(LAUNCHER).instantiate()
	get_tree().root.add_child(launcher)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == LEVEL, "the launcher opens Level 5 (got %s)" % get_tree().current_scene.scene_file_path)
	check(LeaderboardManager.was_skipped(), "a run started from the launcher records no times")
	await physics_frames(30)
	launcher.queue_free()
	LeaderboardManager.clear_skip_detection()


func test_full_run() -> void:
	await _begin()
	var frames_at_start := Engine.get_physics_frames()
	var s1 := await _play_section_1()
	var done := check(s1.done, "full run: section 1")
	done = done and check(await _play_section_2(), "full run: section 2")
	done = done and check(await _play_section_3(), "full run: section 3")
	done = done and check(await _play_section_4(), "full run: section 4")
	done = done and check(await _play_section_5(), "full run: section 5")
	done = done and check(await _play_section_6(), "full run: section 6")
	done = done and check(await _play_section_7(), "full run: section 7")
	done = done and check(await _play_section_8(), "full run: section 8")
	done = done and check(await _walk_into_the_exit(), "full run: the player walks into the exit")
	check(deaths == 0, "full run without a death (%d)" % deaths)
	var frames := Engine.get_physics_frames() - frames_at_start
	metric("full_run_seconds", snappedf(frames / 60.0, 0.01))
	check(frames < START_TO_EXIT_FRAMES, "the scripted run takes %d frames" % frames)
	await _finish()
