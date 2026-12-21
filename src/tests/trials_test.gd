class_name TrialsTest
extends Node

const TILE_SIZE := 16

var session: TestSession

var _pressed_actions: Array[StringName] = []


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
		await SceneChanger.scene_loaded
		await get_tree().process_frame
		if not get_tree().current_scene is EndScreen:
			break
	if player():
		player().get_node("HazardDetector").set_deferred("monitoring", true)
	await physics_frames(30)
	return get_tree().current_scene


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
