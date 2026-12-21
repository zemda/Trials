extends TrialsTest

const STAGING_FRAMES := 400
const LONG_ROUTE := 20

var _choices: Array[String] = []


func _key(keycode: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	await get_tree().process_frame


func _tap(keycode: Key) -> void:
	await _key(keycode, true)
	await _key(keycode, false)


func _menu(screen: EndScreen) -> EndMenu:
	return screen.get_node("%Menu")


func _chest(screen: EndScreen) -> RewardChest:
	return screen.get_node("Vignette").chest


func _listen(screen: EndScreen) -> void:
	_choices.clear()
	var menu := _menu(screen)
	for choice: String in ["play_again_pressed", "level_select_pressed", "main_menu_pressed", "leaderboard_pressed"]:
		menu.connect(choice, func() -> void: _choices.append(choice))
	_chest(screen).opened.connect(func() -> void: _choices.append("reward"))


func _staged(screen: EndScreen) -> void:
	var staging: AnimationPlayer = screen.get_node("%Staging")
	staging.advance(staging.current_animation_length)
	await get_tree().process_frame


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_a_finished_run_lists_every_level_under_its_total() -> void:
	var session := EndScreenFixture.full_run()
	var screen := await EndScreenFixture.open(get_tree(), session)
	if not check(screen != null, "the end screen did not open"):
		return
	await _staged(screen)
	var record := session.record
	var rows: Array[Node] = screen.get_node("%Rows").get_children()
	check(rows.size() == LevelCatalog.levels.size(), "the table has %d rows for %d levels" % [rows.size(), LevelCatalog.levels.size()])
	check(screen.get_node("%Total").text == TimeFormat.clock(record.run_time),
			"the total reads %s, the run took %s" % [screen.get_node("%Total").text, TimeFormat.clock(record.run_time)])
	var beaten := record.levels.filter(func(level: RunRecord.LevelResult) -> bool: return level.beat_best()).size()
	var marked := rows.filter(func(row: Node) -> bool: return row.get_node("Marker").visible).size()
	check(marked == beaten, "%d rows are marked as a new best, the run beat %d" % [marked, beaten])
	check(rows[0].get_node("Level").text == LevelCatalog.levels[0].title, "the first row is %s" % rows[0].get_node("Level").text)
	check(screen.get_node("%Deaths").text == "deaths %d" % record.deaths(), "the footer reads %s" % screen.get_node("%Deaths").text)
	check(screen.get_node("%RunBest").text.begins_with("new best run"), "a faster ranked run reads %s" % screen.get_node("%RunBest").text)
	check(not screen.get_node("%Note").visible, "a ranked full run explains itself: %s" % screen.get_node("%Note").text)


func test_a_single_level_shows_its_own_time_and_why_the_run_is_not_ranked() -> void:
	var session := EndScreenFixture.single_level()
	var screen := await EndScreenFixture.open(get_tree(), session)
	await _staged(screen)
	var level := LevelCatalog.find(session.first_level())
	check(screen.get_node("%Rows").get_child_count() == 1, "a single level shows %d rows" % screen.get_node("%Rows").get_child_count())
	check(screen.get_node("%Total").text == TimeFormat.clock(session.record.levels[0].time), "the total is not the level time")
	check(not screen.get_node("%RunBest").visible, "a single level shows a run best")
	check(screen.get_node("%Note").visible and screen.get_node("%Note").text.contains("single level"),
			"the note reads %s" % screen.get_node("%Note").text)
	check(screen.get_node("%Subtitle").text.contains(level.title), "the subtitle reads %s" % screen.get_node("%Subtitle").text)

	screen = await EndScreenFixture.open(get_tree(), EndScreenFixture.editor_run())
	await _staged(screen)
	check(screen.get_node("%Note").text.contains(RunSession.EDITOR_REASON), "an editor run note reads %s" % screen.get_node("%Note").text)
	check(not screen.get_node("%RunBest").visible, "an editor run shows a run best")


func test_a_longer_catalog_scrolls_above_the_menu() -> void:
	var screen := await EndScreenFixture.open(get_tree(), EndScreenFixture.long_run(LONG_ROUTE))
	await _staged(screen)
	var panel: Control = screen.get_node("UILayer/UI/SummaryPanel")
	var menu := _menu(screen)
	check(panel.get_global_rect().end.y < menu.get_global_rect().position.y,
			"%d levels push the summary to y %.0f, the menu starts at %.0f" % [LONG_ROUTE, panel.get_global_rect().end.y, menu.get_global_rect().position.y])
	var scroll: ScrollContainer = screen.get_node("%RowsScroll")
	var rows: Control = screen.get_node("%Rows")
	check(rows.size.y > scroll.size.y, "the list does not need scrolling at %d levels" % LONG_ROUTE)
	scroll.grab_focus()
	for i in LONG_ROUTE:
		await _tap(KEY_DOWN)
	var last := rows.get_child(rows.get_child_count() - 1) as Control
	check(scroll.get_global_rect().encloses(last.get_global_rect()), "the last row is at %s, outside the list %s" % [last.get_global_rect(), scroll.get_global_rect()])
	await _tap(KEY_DOWN)
	check(_focused() == menu.get_node("PlayAgain"), "down from the end of the list is on %s" % _focused())


func test_keys_held_from_the_last_jump_do_nothing_and_a_later_press_acts_once() -> void:
	var session := EndScreenFixture.full_run()
	var screen := await EndScreenFixture.open(get_tree(), session)
	_listen(screen)
	var menu := _menu(screen)
	await _key(KEY_SPACE, true)
	for i in 4:
		await _tap(KEY_ENTER)
		await _tap(KEY_UP)
	await _key(KEY_SPACE, true, true)
	check(_choices.is_empty() and not menu.is_armed(), "keys during the first moment chose %s" % [_choices])

	for frame in STAGING_FRAMES:
		if menu.is_armed():
			break
		await get_tree().process_frame
	if not check(menu.is_armed(), "the menu never armed"):
		return
	await _key(KEY_SPACE, true, true)
	await _key(KEY_SPACE, false)
	check(_choices.is_empty(), "the held key acted on release: %s" % [_choices])
	check(_focused() == menu.get_node("PlayAgain"), "play again does not have the focus")

	for i in 3:
		await _tap(KEY_ENTER)
	check(_choices == ["play_again_pressed"], "mashing enter chose %s" % [_choices])
	check(not menu.is_armed(), "the menu still takes input after leaving")
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == session.first_level(),
			"play again went to %s" % get_tree().current_scene.scene_file_path)
	check(GameManager.session != session and GameManager.session.mode == session.mode and GameManager.session.record.levels.is_empty(),
			"play again started %s" % GameManager.session)
	await physics_frames(10)


func test_the_reward_never_opens_a_browser_offline() -> void:
	var screen := await EndScreenFixture.open(get_tree(), EndScreenFixture.full_run())
	_listen(screen)
	await _staged(screen)
	var launched := [0]
	screen.get_node("%RickRoll").launched.connect(func() -> void: launched[0] += 1)
	var window_mode := DisplayServer.window_get_mode()
	await _tap(KEY_UP)
	check(_focused() == _chest(screen), "up from the menu does not reach the chest")
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	check(_choices == ["reward"], "opening the reward and pressing on chose %s" % [_choices])
	check(_chest(screen).is_opened(), "the chest did not open")
	check(launched[0] == 0, "an offline run opened the browser")
	check(DisplayServer.window_get_mode() == window_mode, "an offline run changed the window mode")
	await _staged(screen)
	check(screen.get_node("UILayer/UI/Title").text == "CONGRATULATIONS?", "the twist did not happen")
	check(_focused() == _menu(screen).get_node("PlayAgain"), "the focus did not return to the menu after the twist")


func test_the_menu_leads_to_the_level_select_and_the_main_menu() -> void:
	var screen := await EndScreenFixture.open(get_tree(), EndScreenFixture.full_run())
	_listen(screen)
	await _staged(screen)
	var select: Control = screen.get_node("%LevelSelect")
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	check(select.visible, "level select did not open")
	await _tap(KEY_ESCAPE)
	check(not select.visible and _menu(screen).is_armed(), "closing the level select did not bring the menu back")
	check(_focused() == _menu(screen).get_node("PlayAgain"), "the menu did not take the focus back")
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == LevelCatalog.first(), "the level select started %s" % get_tree().current_scene.scene_file_path)
	check(GameManager.session.mode == RunSession.Mode.SINGLE_LEVEL, "the level select started %s" % GameManager.session)
	await physics_frames(30)
	check(get_viewport().get_camera_2d() == player().get_node("Camera2D"), "the level is not seen through the player camera")
	var start_x := player().global_position.x
	press(&"move_right")
	await physics_frames(20)
	await release_inputs()
	check(player().global_position.x > start_x + 20.0, "the player cannot run after the end screen (moved %.1f px)" % (player().global_position.x - start_x))

	screen = await EndScreenFixture.open(get_tree(), EndScreenFixture.full_run())
	await _staged(screen)
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	await SceneChanger.scene_loaded
	check(get_tree().current_scene.scene_file_path == SceneManager.StartScreenPath, "main menu went to %s" % get_tree().current_scene.scene_file_path)
