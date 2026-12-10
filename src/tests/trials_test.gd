class_name TrialsTest
extends Node
## Base class of a headless test case; see TestSession for how cases are run.
##
## Checks do not abort the test: a failed check is recorded and the test goes on,
## so one run reports every broken expectation.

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


## Records a number or string in the summary, for before/after comparisons.
func metric(key: String, value: Variant) -> void:
	session.record_metric(key, value)


func physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Loads a level the way the game does and returns its root node. The player is
## placed at the level start and has input enabled.
func load_level(path: String) -> Node:
	GameManager.prepare_for_new_game()
	GameManager.load_level(path)
	await SceneChanger.scene_loaded
	# LevelManager snapshots the level 0.3 s after it is ready.
	await physics_frames(30)
	return get_tree().current_scene


func player() -> Player:
	return GameManager.get_player()


## Holds an input action down until release() or the end of the test.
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
