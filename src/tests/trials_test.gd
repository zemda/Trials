class_name TrialsTest
extends Node

signal _scene_wait_ended(loaded: bool)

const TILE_SIZE := 16

var session: TestSession

var _pressed_actions: Array[StringName] = []
var _held_keys: Dictionary[Key, bool] = {}


func check(condition: bool, message: String) -> bool:
	if not condition:
		session.record_failure(message)
	return condition


func check_near(actual: float, expected: float, tolerance: float, message: String) -> bool:
	return check(absf(actual - expected) <= tolerance,
			"%s (got %.3f, expected %.3f +/- %.3f)" % [message, actual, expected, tolerance])


func metric(key: String, value: Variant) -> void:
	session.record_metric(key, value)


func physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## a fresh ranked run from path on through the catalog, like a full run
func load_level(path: String) -> Node:
	for attempt in 3:
		while SceneChanger.is_changing_scene():
			await get_tree().process_frame
		if get_tree().current_scene is EndScreen:
			GameManager.delete_player()
			await get_tree().process_frame
		GameManager.start_session(RunSession.new(RunSession.Mode.FULL_RUN, LevelCatalog.route_from(path)))
		await scene_loaded_within()
		await get_tree().process_frame
		if not get_tree().current_scene is EndScreen:
			break
	if player():
		player().get_node("HazardDetector").set_deferred("monitoring", true)
	await physics_frames(30)
	return get_tree().current_scene


## the home outlives a run
func forget_progress() -> void:
	DirAccess.remove_absolute(LevelProgress.DEFAULT_FILE)
	GameManager.progress = LevelProgress.new()


## wall clock, game time runs far ahead of a real load under --fixed-fps
func scene_loaded_within(seconds := 30.0) -> bool:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	var expire := func() -> void:
		if Time.get_ticks_msec() > deadline:
			_scene_wait_ended.emit(false)
	var arrive := func() -> void: _scene_wait_ended.emit(true)
	get_tree().process_frame.connect(expire)
	SceneChanger.scene_loaded.connect(arrive)
	session.watchdog_held = true
	var loaded: bool = await _scene_wait_ended
	session.watchdog_held = false
	get_tree().process_frame.disconnect(expire)
	SceneChanger.scene_loaded.disconnect(arrive)
	return check(loaded, "no scene loaded in %.0f s" % seconds)


func player() -> Player:
	return GameManager.get_player()


## A press made inside a physics tick reads as held one tick before it reads as just pressed; real keys arrive between ticks.
func between_ticks() -> void:
	await get_tree().process_frame


func press(action: StringName) -> void:
	Input.action_press(action)
	if not _pressed_actions.has(action):
		_pressed_actions.append(action)


func release(action: StringName) -> void:
	Input.action_release(action)
	_pressed_actions.erase(action)


func release_inputs() -> void:
	for action in _pressed_actions:
		Input.action_release(action)
	_pressed_actions.clear()
	await get_tree().physics_frame


func key_event(keycode: Key, pressed: bool, shift := false) -> void:
	_send_key(keycode, pressed, shift)
	await between_ticks()


func tap_key(keycode: Key, shift := false) -> void:
	await key_event(keycode, true, shift)
	await key_event(keycode, false, shift)


## for the runner, so that nothing a case left held reaches the next one
func reset_inputs() -> void:
	for keycode: Key in _held_keys.keys():
		_send_key(keycode, false)
	Input.flush_buffered_events()
	for action in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)
	_pressed_actions.clear()
	await get_tree().physics_frame


func _send_key(keycode: Key, pressed: bool, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.shift_pressed = shift
	event.pressed = pressed
	Input.parse_input_event(event)
	if pressed:
		_held_keys[keycode] = true
	else:
		_held_keys.erase(keycode)
