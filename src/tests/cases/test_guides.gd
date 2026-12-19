extends TrialsTest
## every routed level ships a guide that still fits the level, and the pause menu plays it without touching the run

const REACH := 64.0
const EXIT_REACH := 48.0
const GUIDED := "res://levels/level05/Level05.tscn"
const BUTTONS := "Control/CenterContainer/VBoxContainer/"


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
