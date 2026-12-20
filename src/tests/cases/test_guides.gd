extends TrialsTest
## every routed level ships a guide that still fits the level, and the pause menu plays it without touching the run

const REACH := 64.0
const EXIT_REACH := 48.0
const GUIDED := "res://levels/level05/Level05.tscn"
const CRATE_LEVEL := "res://levels/level08/Level08.tscn"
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
	check(playback != null and playback.figure().global_position.distance_to(level.player_start_point.global_position) > 16.0, "the figure moves off the spawn")
	check(not camera.is_current(), "the camera follows the figure")
	check(get_tree().paused and GameManager.get_level_time() == clock, "the run stays paused while the guide plays")
	await _key(KEY_X)
	await _frames(2)
	check(not get_tree().paused, "a key hands control back")
	check(camera.is_current(), "the player's camera is back")
	check(not is_instance_valid(playback) or playback.is_queued_for_deletion(), "the figure is gone")
	check(GameManager.session.is_ranked(), "watching the guide keeps the run ranked")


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


func _snapshot_world(level: LevelManager, world: WorldTrack) -> Dictionary:
	var snap := {}
	for track in world.tracks:
		var node := level.get_node_or_null(track.path) as Node2D
		if node == null or not is_instance_valid(node):
			continue
		snap[track.path] = {
			"node": node,
			"transform": node.global_transform,
			"visible": node.visible,
		}
	return snap


func test_guide_playback_poses_and_restores_world() -> void:
	var level: LevelManager = await load_level(CRATE_LEVEL)
	var leg := Guide.leg_for(level)
	var world := leg.world_track() if leg else null
	if not check(world != null and not world.tracks.is_empty(), "level 8 start leg has world tracks"):
		return
	var pause_screen := await _pause()
	var button: Button = pause_screen.get_node(BUTTONS + "GuideButton")
	if not check(get_tree().paused and button.visible, "the pause menu offers the guide on level 8"):
		GameManager.resume_game()
		return
	var before := _snapshot_world(level, world)
	var player_before := player().global_transform
	button.pressed.emit()
	await _frames(45)
	var moved_any := false
	for path: String in before:
		var node: Node2D = before[path]["node"]
		var orig: Transform2D = before[path]["transform"]
		if node.global_position.distance_to(orig.origin) > 4.0:
			moved_any = true
			break
	check(moved_any, "tracked world nodes move while the guide plays")
	check(player().global_transform == player_before, "the real player does not move during guide playback")
	var press_event := InputEventKey.new()
	press_event.keycode = KEY_X
	press_event.physical_keycode = KEY_X
	press_event.pressed = true
	Input.parse_input_event(press_event)
	Input.flush_buffered_events()
	check(not get_tree().paused, "pressing a key resumes the game")
	var all_restored := true
	for path: String in before:
		var node: Node2D = before[path]["node"]
		if node.global_transform != before[path]["transform"] or node.visible != before[path]["visible"]:
			all_restored = false
			break
	check(all_restored, "every tracked node returns to its exact transform and visibility on hand-back")
	var release_event := InputEventKey.new()
	release_event.keycode = KEY_X
	release_event.physical_keycode = KEY_X
	release_event.pressed = false
	Input.parse_input_event(release_event)
	Input.flush_buffered_events()
	await _frames(2)
	check(GameManager.session.is_ranked(), "watching the guide with moving world keeps the run ranked")
	var viewer_scene := load("res://ui/pause_screen/guide/GuideViewer.tscn") as PackedScene
	get_tree().paused = true
	var snap_before_exit := _snapshot_world(level, world)
	var viewer: GuideViewer = viewer_scene.instantiate()
	get_tree().root.add_child(viewer)
	viewer.watch(leg, level, player())
	await _frames(30)
	viewer.free()
	var exit_restored := true
	for path: String in snap_before_exit:
		var node: Node2D = snap_before_exit[path]["node"]
		if node.global_transform != snap_before_exit[path]["transform"] or node.visible != snap_before_exit[path]["visible"]:
			exit_restored = false
			break
	check(exit_restored, "removing the viewer from the tree restores every tracked node")
	get_tree().paused = false
