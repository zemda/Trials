extends TrialsTest
## a new game from the start screen to the end screen through the real exits, every level played by its route
## a level without one is walked from door to door, its rooms are not played
## TRIALS_SKIP_E2E=1 leaves it out of a run

const SKIP := "TRIALS_SKIP_E2E"
## on top of twice its clean run a scene has this long before the run counts as hung
const SPARE_SECONDS := 300
## from the side of a door to him, in px
const BESIDE := 12.0
## his origin over the floor he stands on, in px
const STANDING := 4.0
## how far under a door that waits for his look a hand may lie that lifts him to it, in px
const DEEPEST := 640.0


func _tap(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func test_a_new_game_plays_through_to_the_end_screen() -> void:
	if OS.has_environment(SKIP):
		print("SKIP test_end_to_end: %s is set" % SKIP)
		return
	await load_level(LevelCatalog.first())
	GameManager.reset_best_times()
	forget_progress()
	GameManager.go_to_main_menu()
	if not await scene_loaded_within():
		return
	await physics_frames(30)
	await _tap("ui_accept")
	if not await scene_loaded_within():
		return
	if not check(get_tree().current_scene.scene_file_path == LevelCatalog.first() and GameManager.session.is_ranked(), "New Game starts a ranked run on the first level"):
		return
	await physics_frames(30)
	var started := Engine.get_physics_frames()
	var played := 0
	var walked := 0
	var scene := get_tree().current_scene
	while not scene is EndScreen:
		var path := scene.scene_file_path
		var level := LevelCatalog.find(path)
		var title := path.get_file().get_basename()
		var route := LevelRoute.for_level(path)
		session.restart_watchdog((level.clean_run * 2 + SPARE_SECONDS) * Engine.physics_ticks_per_second)
		var cleared := false
		if route == null:
			if LevelCatalog.is_epilogue(path):
				cleared = await _walk_the_epilogue(scene as LevelManager)
			else:
				cleared = await _walk_to_the_next_scene(scene as LevelManager, level)
			walked += int(cleared)
			if not cleared or path == level.scenes()[-1]:
				_drop_the_save(level)
		else:
			add_child(route)
			await route.enter(scene)
			cleared = await route.play()
			route.forget_ghost()
			route.queue_free()
			check(cleared, "%s is cleared: %s" % [title, route.failure])
		if cleared:
			var done := path == level.scenes()[-1]
			check(not done or GameManager.get_best_time_for_level(level.path) > 0.0, "%s time was recorded" % level.title)
			check(GameManager.session.is_ranked(), "the run is still ranked after %s" % title)
			played += 1
			scene = get_tree().current_scene
			await physics_frames(30)
			continue
		var next := LevelCatalog.next_after(path)
		if next == "":
			check(false, "the run reaches the end screen, stuck in %s" % title)
			break
		push_warning("END TO END: jumping from %s to %s" % [title, next])
		scene = await load_level(next)
	metric("levels_played", played)
	metric("scenes_walked_by_doors", walked)
	metric("frames", Engine.get_physics_frames() - started)
	GameManager.reset_best_times()


## one scene of a level: back at its last flag as a continued run is, one death, through the door
func _walk_to_the_next_scene(level: LevelManager, info: LevelInfo) -> bool:
	var path := level.scene_file_path
	var title := path.get_file().get_basename()
	var scenes := PackedStringArray([info.path]) + info.acts
	var act := scenes.find(path)
	var saves := GameManager.saves
	if act == 0:
		# a save from here on, the levels before are played without one
		saves.enabled = true
		saves.start(GameManager.session)
		saves.advance(path)
		saves.enter(level)
	await _until_he_is_back(level)
	var door := _door_of(level)
	if not check(door != null, "%s has no door that leads on" % title):
		return false
	var flag := _flag_nearest(level, door.global_position)
	if flag != null:
		var state := level.save_state()
		state.checkpoint = level.get_path_to(flag)
		level.load_state(state)
		await _until_he_is_back(level)
		check(flag.is_latest(), "%s: he is not on the flag %s" % [title, state.checkpoint])
	var deaths := GameManager.session.record.total_deaths()
	await _restart(level)
	check(GameManager.session.record.total_deaths() == deaths + 1, "%s: a death is not counted" % title)
	if act == 1 and flag != null:
		level = await _leave_and_continue(level)
		if level == null:
			return false
		door = _door_of(level)
	var time := GameManager.session.clock.time
	var level_start := GameManager.session.clock.level_start
	var from := level.respawn_position()
	if not check(await _walk_through(level, door, from), "%s: the door does not take him on" % title):
		return false
	var session := GameManager.session
	check(session.clock.time > time, "%s: the clock does not run on" % title)
	if act < scenes.size() - 1:
		check(is_equal_approx(session.clock.level_start, level_start), "%s: the level's time starts over in the next act" % title)
		var run := saves.find(SavedRun.FULL_RUN_PLACE)
		check(run != null and run.scene == scenes[act + 1] and run.session.record.total_deaths() == session.record.total_deaths()
				and session.record.total_deaths() > deaths, "%s: the save does not keep the act and the deaths" % title)
	else:
		check(session.record.levels[-1].path == info.path and session.record.levels[-1].deaths >= scenes.size(),
				"%s does not end with the deaths of all its acts" % info.title)
	return true


func _walk_the_epilogue(level: LevelManager) -> bool:
	var title := level.scene_file_path.get_file().get_basename()
	await _until_he_is_back(level)
	var before := _result()
	await _restart(level)
	if not check(await _walk_through(level, _door_of(level), level.respawn_position()), "%s: the door does not take him on" % title):
		return false
	check(_result() == before, "%s changes the time or the deaths: %s, before %s" % [title, _result(), before])
	return true


func _result() -> Array:
	var session := GameManager.session
	return [session.clock.time, session.record.total_deaths(), session.record.levels.size()]


func _restart(level: LevelManager) -> void:
	await between_ticks()
	press(RestartInput.ACTION)
	await physics_frames(2)
	release(RestartInput.ACTION)
	await _until_he_is_back(level)


func _drop_the_save(level: LevelInfo) -> void:
	GameManager.saves.finish()
	GameManager.saves.enabled = false
	DirAccess.remove_absolute(SavedGhost.path_for(level.path))


func _leave_and_continue(level: LevelManager) -> LevelManager:
	var path := level.scene_file_path
	var flag := level.get_path_to(level.current_checkpoint())
	var deaths := GameManager.session.record.total_deaths()
	var time := GameManager.session.clock.time
	GameManager.go_to_main_menu()
	if not await scene_loaded_within():
		return null
	var run := GameManager.saves.find(SavedRun.FULL_RUN_PLACE)
	if not check(run != null and run.still_fits(), "the run left in %s is not offered again" % path):
		return null
	GameManager.continue_run(run)
	if not await scene_loaded_within():
		return null
	var back := get_tree().current_scene as LevelManager
	await _until_he_is_back(back)
	check(back.scene_file_path == path and back.get_path_to(back.current_checkpoint()) == flag,
			"the run goes on in %s, not at the flag it was left at" % back.scene_file_path)
	check(GameManager.session.record.total_deaths() == deaths and GameManager.session.clock.time >= time,
			"leaving %s loses deaths or time" % path)
	return back


func _until_he_is_back(level: LevelManager) -> void:
	while level.is_respawning() or LoadingScreen.is_shown():
		await get_tree().physics_frame
	await physics_frames(10)


## a threshold with a way out stays in its act, an exit that is switched off leads nowhere yet
func _door_of(level: LevelManager) -> Node2D:
	for exit: Node2D in get_tree().get_nodes_in_group("level_exit"):
		var stays := exit is Threshold and (exit as Threshold).way_out != Vector2.ZERO
		var is_off := exit is Area2D and not (exit as Area2D).monitoring
		if level.is_ancestor_of(exit) and not stays and not is_off:
			return exit
	return null


func _flag_nearest(level: LevelManager, spot: Vector2) -> Checkpoint:
	var nearest: Checkpoint = null
	for flag: Checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		# one that is switched off cannot be taken yet
		if level.is_ancestor_of(flag) and flag.monitoring and (nearest == null
				or flag.global_position.distance_squared_to(spot) < nearest.global_position.distance_squared_to(spot)):
			nearest = flag
	return nearest


## true once the next scene is there
func _walk_through(level: LevelManager, door: Node2D, from: Vector2) -> bool:
	var opening := _opening_of(door)
	var middle := opening.get_center().x
	var arrived: Array[bool] = [false]
	var arrive := func() -> void: arrived[0] = true
	SceneChanger.scene_loaded.connect(arrive)
	var taken := func() -> bool:
		return arrived[0] or GameManager.is_loading() or (LoadingScreen.is_shown() and not player().is_dead)
	# a walking house or the scene itself hands him to such a door, nobody walks into it
	var handed := door is Threshold and (opening.size == Vector2.ZERO or not door.get_incoming_connections().is_empty())
	if handed:
		# the clock of the run has to move before it is taken
		await physics_frames(10)
		(door as Threshold).take()
		await _until(taken, 600)
	else:
		await _look_at_what_stands_before(level, door)
	var asks := (door as Blink).looking if door is Blink and not handed else 0
	if asks != 0:
		await _look_from_the_hand(opening, asks, taken)
	for spot: Vector2 in [] if handed or asks != 0 else _spots_at(opening, from):
		player().teleport(spot)
		player().velocity = Vector2.ZERO
		player().camera.cut()
		var side := signf(middle - spot.x)
		if side != 0.0:
			var walk := &"move_right" if side > 0.0 else &"move_left"
			press(walk)
			await _until(func() -> bool: return taken.call() or (player().global_position.x - middle) * side >= 0.0, 90)
			release(walk)
		# the last door of a level may shut only on a leap
		for leap in 4:
			if taken.call() or player().is_dead:
				break
			press(&"move_up")
			await _until(taken, 20)
			release(&"move_up")
			await _until(func() -> bool: return taken.call() or player().is_on_floor(), 90)
		if taken.call():
			break
		await _until_he_is_back(level)
	if taken.call() and not arrived[0]:
		await scene_loaded_within()
	SceneChanger.scene_loaded.disconnect(arrive)
	return arrived[0]


## stone that hides the way out falls once he has run past it and looks back
func _look_at_what_stands_before(level: LevelManager, door: Node2D) -> void:
	for stone: FallsToDust in level.find_children("*", "FallsToDust", true, false):
		if stone.get_node_or_null(stone.behind) != door or stone.is_dust:
			continue
		player().teleport(stone.global_position + Vector2(stone.when_past + BESIDE, -STANDING))
		player().velocity = Vector2.ZERO
		player().camera.cut()
		await _look(-1)
		await _until(door.can_process, 600)


## a door that waits for his look: he stands under it and looks away until the stone has lifted him, then he looks at it
func _look_from_the_hand(opening: Rect2, side: int, taken: Callable) -> void:
	player().teleport(_deepest_under(opening))
	player().velocity = Vector2.ZERO
	player().camera.cut()
	await _until(player().is_on_floor, 60)
	await _look(-side)
	await _until(func() -> bool: return player().is_dead or player().is_on_floor() and opening.has_point(player().global_position), 600)
	await physics_frames(30)
	if check(not taken.call(), "a door that waits for his look takes him while he looks away"):
		await _look(side)
		await _until(taken, 60)


func _look(side: int) -> void:
	var key := &"move_right" if side > 0 else &"move_left"
	press(key)
	await physics_frames(2)
	release(key)


## where nothing hangs between him on the floor and the door
func _deepest_under(opening: Rect2) -> Vector2:
	var deepest := opening.get_center()
	for x in range(roundi(opening.position.x + BESIDE), roundi(opening.end.x - BESIDE) + 1, 8):
		var below := minf(_floor_under(Vector2(x - BESIDE, opening.end.y)), _floor_under(Vector2(x + BESIDE, opening.end.y)))
		if below - STANDING > deepest.y:
			deepest = Vector2(x, below - STANDING)
	return deepest


## its height, the one he looks from if there is none
func _floor_under(top: Vector2) -> float:
	var down := PhysicsRayQueryParameters2D.create(top, top + Vector2(0.0, DEEPEST), player().collision_mask)
	var hit := player().get_world_2d().direct_space_state.intersect_ray(down)
	return top.y if hit.is_empty() else (hit.position as Vector2).y


func _until(done: Callable, frames: int) -> void:
	for i in frames:
		if done.call():
			return
		await get_tree().physics_frame


func _opening_of(door: Node2D) -> Rect2:
	var threshold := door as Threshold
	if threshold != null:
		var extent := Vector2(threshold.size * TILE_SIZE)
		return Rect2(threshold.global_position - extent / 2.0, extent)
	var shape: CollisionShape2D = door.find_children("*", "CollisionShape2D", true, false)[0]
	return shape.global_transform * shape.shape.get_rect()


## on the floor beside the door, the side he comes from first, then over it for one that hangs or is a pit
func _spots_at(opening: Rect2, from: Vector2) -> Array[Vector2]:
	var center := opening.get_center()
	var near := -1.0 if from.x < center.x else 1.0
	var spots: Array[Vector2] = []
	for side: float in [near, -near]:
		var x := center.x + side * (opening.size.x / 2.0 + BESIDE)
		var down := PhysicsRayQueryParameters2D.create(Vector2(x, center.y), Vector2(x, opening.end.y + TILE_SIZE), player().collision_mask)
		var floor_hit := player().get_world_2d().direct_space_state.intersect_ray(down)
		if not floor_hit.is_empty():
			spots.append(Vector2(x, floor_hit.position.y - STANDING))
	spots.append(Vector2(center.x, opening.position.y - TILE_SIZE))
	return spots
