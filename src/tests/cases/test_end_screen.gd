extends TrialsTest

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
