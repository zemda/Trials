extends TrialsTest

const SETTINGS_SCENE := preload("res://ui/settings_screen/SettingsScreen.tscn")
const START_SCENE := preload("res://ui/start_screen/StartScreen.tscn")


func _tap(keycode: Key, shift := false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.shift_pressed = shift
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _wait(frames: int) -> void:
	for frame in frames:
		await get_tree().process_frame


func _focused_in(root: Node) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused != null and root.is_ancestor_of(focused)


func test_settings_switch_tabs_adjust_and_close_with_keys() -> void:
	var settings: Control = SETTINGS_SCENE.instantiate()
	add_child(settings)
	await _wait(2)
	settings.show_settings()
	await _wait(2)
	var tabs: TabContainer = settings.get_node("VBoxContainer/TabContainer")
	check(_focused_in(tabs.get_current_tab_control()), "the first tab did not take the focus")
	var slider := get_viewport().gui_get_focus_owner() as HSlider
	check(slider != null, "the audio tab does not start on a slider")
	if slider != null:
		var before := slider.value
		await _tap(KEY_LEFT)
		check(slider.value < before, "the arrow key did not move the slider")
	await _tap(KEY_TAB)
	check(tabs.current_tab == 1 and _focused_in(tabs.get_current_tab_control()), "Tab did not open the next tab with focus in it")
	await _tap(KEY_TAB, true)
	await _tap(KEY_Q)
	check(tabs.current_tab == 2, "Q did not wrap to the last tab")
	await _tap(KEY_E)
	check(tabs.current_tab == 0, "E did not wrap to the first tab")

	await _tap(KEY_TAB)
	await _tap(KEY_TAB)
	check(tabs.current_tab == 2, "could not reach the controls tab")
	await _tap(KEY_ENTER)
	check((tabs.get_current_tab_control() as KeybindPanel).is_capturing(), "Enter did not start a rebind")
	await _tap(KEY_ESCAPE)
	check(settings.visible and not (tabs.get_current_tab_control() as KeybindPanel).is_capturing(), "Esc did not just cancel the rebind")
	var panel := tabs.get_current_tab_control() as KeybindPanel
	var first := get_viewport().gui_get_focus_owner()
	await _tap(KEY_DOWN)
	var below := get_viewport().gui_get_focus_owner()
	check(below != first and absf(below.global_position.x - first.global_position.x) < 1.0, "Down did not keep the slot column")
	await _tap(KEY_RIGHT)
	check(get_viewport().gui_get_focus_owner().global_position.x > below.global_position.x, "Right did not move to the next slot")
	await _tap(KEY_LEFT)
	var events_before := InputMap.action_get_events("move_right").size()
	await _tap(KEY_DELETE)
	await _wait(3)
	check(InputMap.action_get_events("move_right").size() == events_before - 1, "Delete did not clear the slot")
	check(get_viewport().gui_get_focus_owner() != null, "the grid lost its focus after clearing")
	panel.apply_saved()
	await _tap(KEY_ESCAPE)
	await _wait(30)
	check(not settings.visible, "Esc did not close the settings")
	settings.queue_free()


func test_pause_screen_closes_with_escape_and_opens_from_the_game() -> void:
	await load_level(LevelCatalog.first())
	await _tap(KEY_ESCAPE)
	check(get_tree().paused, "Esc in the game did not pause")
	await _wait(10)
	check(_focused_in(get_tree().get_first_node_in_group("pause_screen")), "the pause menu has no focus")
	await _tap(KEY_ESCAPE)
	check(not get_tree().paused, "Esc in the pause menu did not resume")


func test_start_screen_opens_and_closes_its_screens_with_keys() -> void:
	var start: Node = START_SCENE.instantiate()
	add_child(start)
	await _wait(5)
	var screens := {start.settings_container: 2, start.stats_container: 3, start.level_select: 1}
	for screen: Control in screens:
		start.show_main_menu()
		await _wait(40)
		for step in screens[screen]:
			await _tap(KEY_S)
		await _tap(KEY_ENTER)
		await _wait(30)
		check(screen.visible and _focused_in(screen), "%s did not open with focus" % screen.name)
		await _tap(KEY_ESCAPE)
		await _wait(40)
		check(not screen.visible and start.main_container.visible, "Esc did not return from %s" % screen.name)
	start.queue_free()
