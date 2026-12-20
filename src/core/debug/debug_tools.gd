class_name DebugTools
extends Node

const LEVEL_SKIP := "level skip"


static func enabled() -> bool:
	return OS.is_debug_build()


var _fly := FlyMode.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_fly)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_Z:
		_fly.toggle()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"ui_cancel"):
		_skip_level()


func _skip_level() -> void:
	var level := get_tree().current_scene as LevelManager
	if level == null or level.is_completed():
		return
	GameManager.session.mark_unranked(LEVEL_SKIP)
	level.complete()
