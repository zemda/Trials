class_name RickRoll
extends Node

signal launched

const URL := "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
const MINIMIZE_DELAY := 0.1


func launch() -> void:
	if RunEnv.is_offline():
		return
	OS.shell_open(URL)
	launched.emit()
	if OS.has_feature("web"):
		return
	await get_tree().create_timer(MINIMIZE_DELAY).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
