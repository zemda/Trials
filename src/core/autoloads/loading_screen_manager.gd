extends Node

var _screen: CanvasLayer
var _dark: Dark
var _shown := false


func _ready() -> void:
	_screen = SceneManager.get_loading_screen_instance()
	add_child(_screen)


func is_shown() -> bool:
	return _shown


func show_loading_screen(show_progress: bool = true, title: String = "") -> void:
	if _shown:
		return
	_shown = true
	_screen.show_loading_screen(show_progress, title)


## the world is still on its way to the browser, which takes too long to wait in the dark
func show_arrival(share: float, title: String) -> void:
	if not _screen.visible:
		_screen.show_loading_screen(true, title)
	_screen.show_arrival(share)


## the light around the player goes out instead, done when nothing can be seen any more
func go_dark(dark := Dark.new()) -> Dark:
	_shown = true
	_dark = dark
	add_child(_dark)
	await _dark.close()
	return _dark


func hide_loading_screen() -> void:
	if not _shown:
		return
	_shown = false
	if _dark == null or _screen.visible:
		_screen.hide_loading_screen()
	if _dark != null:
		_dark.open()
		_dark = null


func update_progress(value: float) -> void:
	if _shown:
		_screen.update_progress(value)
