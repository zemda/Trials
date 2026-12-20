extends Node

var _screen: CanvasLayer
var _shown := false


func _ready() -> void:
	_screen = SceneManager.get_loading_screen_instance()
	get_tree().root.add_child.call_deferred(_screen)


func is_shown() -> bool:
	return _shown


func show_loading_screen(show_progress: bool = true, title: String = "") -> void:
	if _shown:
		return
	_shown = true
	_screen.show_loading_screen(show_progress, title)


func hide_loading_screen() -> void:
	if not _shown:
		return
	_shown = false
	_screen.hide_loading_screen()


func update_progress(value: float) -> void:
	if _shown:
		_screen.update_progress(value)
