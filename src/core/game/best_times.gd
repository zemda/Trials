class_name BestTimes
extends RefCounted

const DEFAULT_FILE := "user://game_times.cfg"
const LEVELS := "level_times"
const RUNS := "run_times"
const RUN := "best_time"
const COURSES := "level_courses"
const KEY := "VeLiCeTaJne h3sl0, n1k0mu h0 nerik3jte pls..."

var _file: String
var _config := ConfigFile.new()


func _init(file: String = DEFAULT_FILE) -> void:
	_file = file
	reload()


func reload() -> void:
	var found := SaveFile.newest(_file)
	if not FileAccess.file_exists(found):
		return
	var loaded := ConfigFile.new()
	if loaded.load_encrypted_pass(found, KEY) != OK:
		push_error("BestTimes: cannot read " + _file)
		return
	_config = loaded
	_raise_older_courses()


func level(path: String) -> float:
	return _time(LEVELS, path)


func run() -> float:
	return _time(RUNS, RUN)


func level_times() -> Dictionary[String, float]:
	var times: Dictionary[String, float] = {}
	if _config.has_section(LEVELS):
		for path in _config.get_section_keys(LEVELS):
			if level(path) > 0.0:
				times[path] = level(path)
	return times


func offer_level(path: String, time: float) -> bool:
	return _offer(LEVELS, path, time)


func offer_run(time: float) -> bool:
	return _offer(RUNS, RUN, time)


func forget() -> void:
	_config = ConfigFile.new()
	for file: String in [_file, _file + SaveFile.TEMP]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _time(section: String, key: String) -> float:
	if key == "":
		return 0.0
	var value: Variant = _config.get_value(section, key, 0.0)
	return value if value is float else 0.0


func _offer(section: String, key: String, time: float) -> bool:
	var best := _time(section, key)
	if best > 0.0 and time >= best:
		return false
	_config.set_value(section, key, time)
	if section == LEVELS:
		_mark_course(key)
	_save()
	return true


# time and course go into one write, a kill cannot raise it twice
func _raise_older_courses() -> void:
	var changed := false
	for path: String in level_times():
		var info := LevelCatalog.find(path)
		if info == null:
			continue
		var ran_on := str(_config.get_value(COURSES, path, ""))
		if ran_on != info.course:
			_config.set_value(LEVELS, path, level(path) + info.older_courses.get(ran_on, 0.0))
			_mark_course(path)
			changed = true
	if changed:
		_save()


func _mark_course(path: String) -> void:
	var info := LevelCatalog.find(path)
	if info != null:
		_config.set_value(COURSES, path, info.course)


func _save() -> void:
	if not SaveFile.replace(_file, _config.save_encrypted_pass.bind(KEY)):
		push_error("BestTimes: cannot save " + _file)
