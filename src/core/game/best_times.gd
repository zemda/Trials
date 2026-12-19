class_name BestTimes
extends RefCounted

const DEFAULT_FILE := "user://game_times.cfg"
const LEVELS := "level_times"
const RUNS := "run_times"
const RUN := "best_time"
const KEY := "VeLiCeTaJne h3sl0, n1k0mu h0 nerik3jte pls..."

var _file: String
var _config := ConfigFile.new()


func _init(file: String = DEFAULT_FILE) -> void:
	_file = file
	reload()


func reload() -> void:
	if not FileAccess.file_exists(_file):
		return
	var loaded := ConfigFile.new()
	if loaded.load_encrypted_pass(_file, KEY) != OK:
		push_error("BestTimes: cannot read " + _file)
		return
	_config = loaded


## 0.0 when the level has no time yet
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


## keeps the time only when it beats the saved one
func offer_level(path: String, time: float) -> bool:
	return _offer(LEVELS, path, time)


func offer_run(time: float) -> bool:
	return _offer(RUNS, RUN, time)


func forget() -> void:
	_config = ConfigFile.new()
	if FileAccess.file_exists(_file):
		DirAccess.remove_absolute(_file)


# older saves also hold an "initialized" flag in each section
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
	if _config.save_encrypted_pass(_file, KEY) != OK:
		push_error("BestTimes: cannot save " + _file)
	return true
