class_name RunRecord
extends RefCounted

signal death_added

var levels: Array[LevelResult] = []
var run_time := 0.0
var run_best_before := 0.0
var _deaths_in_level := 0


class LevelResult:
	var path: String
	var time: float
	var best_before: float
	var deaths: int

	func _init(level_path: String, level_time: float, previous_best: float, death_count: int) -> void:
		path = level_path
		time = level_time
		best_before = previous_best
		deaths = death_count

	func beat_best() -> bool:
		return best_before <= 0.0 or time < best_before


static func from_save(data: Dictionary) -> RunRecord:
	var record := RunRecord.new()
	for level: Dictionary in data.levels:
		record.levels.append(LevelResult.new(level.path, level.time, level.best_before, level.deaths))
	record._deaths_in_level = data.deaths_in_level
	record.set_run_time(data.run_time, data.run_best_before)
	return record


func to_save() -> Dictionary:
	var results: Array[Dictionary] = []
	for level in levels:
		results.append({"path": level.path, "time": level.time, "best_before": level.best_before, "deaths": level.deaths})
	return {
		"levels": results,
		"deaths_in_level": _deaths_in_level,
		"run_time": run_time,
		"run_best_before": run_best_before,
	}


func add_death() -> void:
	_deaths_in_level += 1
	death_added.emit()


func add_level(path: String, time: float, best_before: float) -> void:
	levels.append(LevelResult.new(path, time, best_before, _deaths_in_level))
	_deaths_in_level = 0


func set_run_time(time: float, best_before: float) -> void:
	run_time = time
	run_best_before = best_before


func beat_run_best() -> bool:
	return run_best_before <= 0.0 or run_time < run_best_before


func deaths() -> int:
	var total := 0
	for level in levels:
		total += level.deaths
	return total


func total_deaths() -> int:
	return deaths() + _deaths_in_level
