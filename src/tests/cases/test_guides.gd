extends TrialsTest
## every routed level ships a guide that still fits the level, and the pause menu plays it without touching the run

const REACH := 64.0
const EXIT_REACH := 48.0
const GUIDED := "res://levels/level05/Level05.tscn"
const CRATE_LEVEL := "res://levels/level08/Level08.tscn"
const WIND_LEVEL := "res://levels/level06/Level06.tscn"
const PLATFORM_LEVEL := "res://levels/level02/Level02.tscn"
const BUTTONS := "Control/CenterContainer/Menu/VBoxContainer/"


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _pause() -> Node:
	await _key(KEY_P)
	for i in 60:
		if get_tree().paused:
			break
		await get_tree().process_frame
	return get_tree().get_first_node_in_group("pause_screen")


func _flag_near(layout: LevelLayout, at: Vector2) -> Vector2:
	var best := Vector2.INF
	for checkpoint in layout.checkpoints:
		if at.distance_to(checkpoint.origin) < at.distance_to(best):
			best = checkpoint.origin
	return best


func _check_fits(guide: Guide, route: LevelRoute, layout: LevelLayout) -> void:
	var title := layout.level_name()
	if not check(guide.legs.size() == route.leg_count(), "%s: the guide has %d legs, the route %d" % [title, guide.legs.size(), route.leg_count()]):
		return
	for i in route.leg_count():
		var leg := guide.legs[i]
		var origin := layout.spawn if i == 0 else _flag_near(layout, route.leg_from(i) * RoutePlayer.T)
		check(leg.name == route.leg_name(i), "%s leg %d is %s in the guide, %s in the route" % [title, i, leg.name, route.leg_name(i)])
		check(leg.origin.distance_to(origin) < Guide.ORIGIN_SLACK, "%s %s: the guide starts at %s, its checkpoint is at %s" % [title, leg.name, leg.origin, origin])
		check(absf(leg.start().x - leg.origin.x) < REACH and leg.start().y > leg.origin.y - REACH, "%s %s: the recording starts at %s, away from %s" % [title, leg.name, leg.start(), leg.origin])
		check(leg.lines.size() == leg.run().sample_count() and leg.shot_ends.size() == leg.shot_times.size() and leg.shot_targets.size() == leg.shot_times.size(),
				"%s %s: the hook track does not match the recording" % [title, leg.name])
		var world := leg.world_track()
		check(world != null and world.sample_count == leg.run().sample_count(),
				"%s %s: the world track does not match the recording" % [title, leg.name])
		if i + 1 < route.leg_count():
			check(leg.end().distance_to(guide.legs[i + 1].origin) < REACH, "%s %s: ends at %s, away from the next checkpoint" % [title, leg.name, leg.end()])
		else:
			var in_exit := layout.exits.any(func(exit: Vector2) -> bool: return leg.end().distance_to(exit) < EXIT_REACH)
			check(leg.ends_in_exit and in_exit, "%s %s: ends at %s, not in the exit" % [title, leg.name, leg.end()])


func test_every_routed_level_has_a_guide_that_fits_it() -> void:
	for level in LevelCatalog.levels:
		var route := LevelRoute.for_level(level.path)
		if route == null:
			continue
		var guide := Guide.load_for(level.path)
		if check(guide != null, "%s has a route but no guide, run tests/tools/record_guides.tscn" % level.title):
			_check_fits(guide, route, LevelLayout.read(level.path))
		route.free()


func test_show_me_the_way_plays_the_leg_and_hands_back_on_a_key() -> void:
	var level: LevelManager = await load_level(GUIDED)
	var camera: Camera2D = player().get_node("Camera2D")
	var pause_screen := await _pause()
	var button: Button = pause_screen.get_node(BUTTONS + "GuideButton")
	if not check(get_tree().paused and button.visible, "the pause menu offers the guide (paused %s, shown %s)" % [get_tree().paused, button.visible]):
		GameManager.resume_game()
		return
	var clock := GameManager.get_level_time()
	button.pressed.emit()
	await _frames(90)
	var playback: GuidePlayback = level.find_children("*", "GuidePlayback", false, false).front()
	check(playback != null and playback.time > 1.0 and playback.figure().visible, "the guide figure plays")
	for i in 120:
		if playback.figure().global_position.distance_to(level.player_start_point.global_position) > 16.0:
			break
		await get_tree().process_frame
	check(playback.figure().global_position.distance_to(level.player_start_point.global_position) > 16.0, "the figure moves off the spawn")
	check(not camera.is_current(), "the camera follows the figure")
	check(get_tree().paused and GameManager.get_level_time() == clock, "the run stays paused while the guide plays")
	await _key(KEY_X)
	await _frames(2)
	check(not get_tree().paused, "a key hands control back")
	check(camera.is_current(), "the player's camera is back")
	check(not is_instance_valid(playback) or playback.is_queued_for_deletion(), "the figure is gone")
	check(GameManager.session.is_ranked(), "watching the guide keeps the run ranked")


func test_wind_keeps_moving_while_the_guide_plays() -> void:
	var level: LevelManager = await load_level(WIND_LEVEL)
	var pause_screen := await _pause()
	(pause_screen.get_node(BUTTONS + "GuideButton") as Button).pressed.emit()
	await _frames(5)
	var visuals := level.find_children("*", "WindZoneVisual", true, false)
	if not check(not visuals.is_empty() and get_tree().paused, "the wind level has wind visuals and the guide pauses the tree"):
		return
	var before: Array[float] = []
	for visual in visuals:
		before.append(visual._flow + visual._clock)
	await _frames(20)
	var moved := false
	for i in visuals.size():
		moved = moved or visuals[i]._flow + visuals[i]._clock != before[i]
	check(moved, "a wind zone animates during the guide")
	await _key(KEY_X)
	await _frames(2)


func test_a_level_without_a_guide_hides_the_entry() -> void:
	var unguided := ""
	for level in LevelCatalog.levels:
		if Guide.load_for(level.path) == null:
			unguided = level.path
			break
	if unguided == "":
		return
	await load_level(unguided)
	var pause_screen := await _pause()
	check(not (pause_screen.get_node(BUTTONS + "GuideButton") as Button).visible, "the guide entry is hidden")
	await _key(KEY_DOWN)
	check((pause_screen.get_node(BUTTONS + "SettingsButton") as Button).has_focus(), "down from Continue skips the hidden entry")
	GameManager.resume_game()


func test_three_deaths_at_one_checkpoint_offer_the_guide() -> void:
	await load_level(GUIDED)
	var prompt: Label = get_tree().get_first_node_in_group("pause_screen").get_node("GuidePrompt")
	for i in 3:
		check(prompt.modulate.a == 0.0, "no offer after %d deaths" % i)
		player().die()
		for j in 600:
			await get_tree().physics_frame
			if not player().is_dead and player().is_physics_processing():
				break
	await physics_frames(20)
	check(prompt.modulate.a > 0.5, "the third death offers the guide")


func _track_span(track: WorldTrack.Track) -> float:
	var best := 0.0
	var p0 := track.pos_at(0)
	for i in range(1, track.positions.size()):
		best = maxf(best, p0.distance_to(track.positions[i]))
	return best


func _has_moving_track(guide: Guide, fragment: String, min_move: float) -> bool:
	for leg in guide.legs:
		var world := leg.world_track()
		if world == null:
			continue
		for track in world.tracks:
			if track.path.contains(fragment) and _track_span(track) >= min_move:
				return true
	return false


func test_guides_record_moving_world_tracks() -> void:
	var crate_guide := Guide.load_for(CRATE_LEVEL)
	if check(crate_guide != null, "level 8 has a guide"):
		check(_has_moving_track(crate_guide, "HookCrate", 32.0), "level 8 guide records a moving hook crate")
		check(_has_moving_track(crate_guide, "Carriage", 32.0), "level 8 guide records a moving rail carriage")
	var platform_guide := Guide.load_for(PLATFORM_LEVEL)
	if check(platform_guide != null, "level 2 has a guide"):
		check(_has_moving_track(platform_guide, "MovingPlatform", 32.0), "level 2 guide records a moving platform")


func test_guide_world_is_translucent_copies_and_leaves_the_real_world_alone() -> void:
	var level: LevelManager = await load_level(CRATE_LEVEL)
	var leg := Guide.leg_for(level)
	var world := leg.world_track() if leg else null
	if not check(world != null and not world.tracks.is_empty(), "level 8 start leg has world tracks"):
		return
	var real_before := {}
	for track in world.tracks:
		var node := level.get_node_or_null(track.path) as Node2D
		if node != null:
			real_before[node] = [node.global_transform, node.visible]
	var playback := GuidePlayback.new()
	level.add_child(playback)
	playback.play(leg, player(), level)
	var copies := playback.figure().get_world_playback()
	if not check(copies != null and copies.copy_count() > 0, "the guide builds world copies"):
		playback.free()
		return
	var run := leg.run()
	var moved_any := false
	var tinted := true
	for i in range(0, run.sample_count(), 5):
		playback.figure().set_manual_time(run.times[i])
		for track in world.tracks:
			var copy := copies.copy_for(track.path)
			if copy == null or not copy.visible:
				continue
			tinted = tinted and copy.modulate == GhostPlayback.TINT
			var node := level.get_node_or_null(track.path) as Node2D
			moved_any = moved_any or (node != null and copy.global_position.distance_to(node.global_position) > 4.0)
	check(tinted, "world copies use the ghost tint")
	check(moved_any, "a world copy leaves its real node behind while the guide plays")
	var untouched := true
	for node: Node2D in real_before:
		untouched = untouched and node.global_transform == real_before[node][0] and node.visible == real_before[node][1]
	check(untouched, "the real world is not moved by the guide")
	playback.free()
	check(copies.container() == null or not is_instance_valid(copies.container()), "the copies go away with the guide")
