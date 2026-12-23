class_name LevelProgress
extends RefCounted

const DEFAULT_FILE := "user://progress.cfg"
const REACHED := "reached"
const SEEN := "seen"

var _file: String
var _config := ConfigFile.new()


func _init(file: String = DEFAULT_FILE) -> void:
	_file = file
	var found := SaveFile.newest(_file)
	if FileAccess.file_exists(found):
		_config.load(found)


func has_reached(path: String) -> bool:
	return _config.get_value(REACHED, path, false)


func mark_reached(path: String) -> void:
	_mark(REACHED, path)


func has_seen_epilogue(path: String) -> bool:
	return _config.get_value(SEEN, path, false)


func mark_epilogue_seen(path: String) -> void:
	_mark(SEEN, path)


func mark_finished(path: String) -> void:
	var next := LevelCatalog.next_after(path)
	if next != "":
		mark_reached(next)


## the first level is always open, the rest once reached in a run or after finishing the one before
func is_unlocked(path: String) -> bool:
	return path == LevelCatalog.first() or has_reached(path)


func _mark(section: String, path: String) -> void:
	if _config.get_value(section, path, false):
		return
	_config.set_value(section, path, true)
	if not SaveFile.replace(_file, _config.save):
		push_error("LevelProgress: cannot save " + _file)
