class_name LevelProgress
extends RefCounted

const DEFAULT_FILE := "user://progress.cfg"
const SECTION := "reached"

var _file: String
var _config := ConfigFile.new()


func _init(file: String = DEFAULT_FILE) -> void:
	_file = file
	if FileAccess.file_exists(_file):
		_config.load(_file)


func has_reached(path: String) -> bool:
	return _config.get_value(SECTION, path, false)


func mark_reached(path: String) -> void:
	if has_reached(path):
		return
	_config.set_value(SECTION, path, true)
	_config.save(_file)


func mark_finished(path: String) -> void:
	var next := LevelCatalog.next_after(path)
	if next != "":
		mark_reached(next)


## the first level is always open, the rest once reached in a run or after finishing the one before
func is_unlocked(path: String) -> bool:
	return path == LevelCatalog.first() or has_reached(path)
