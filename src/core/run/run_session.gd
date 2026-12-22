class_name RunSession
extends RefCounted

enum Mode { FULL_RUN, SINGLE_LEVEL, EDITOR }

const EDITOR_REASON := "editor run"

var mode: Mode
var route: PackedStringArray
var record := RunRecord.new()
var clock := RunClock.new()
## every level of the run draws its luck from this
var _dice := randi()
var _unranked_reason := ""


func _init(run_mode: Mode, levels: PackedStringArray) -> void:
	mode = run_mode
	route = levels
	if mode == Mode.EDITOR:
		_unranked_reason = EDITOR_REASON


static func full_run() -> RunSession:
	return RunSession.new(Mode.FULL_RUN, LevelCatalog.route_from(LevelCatalog.first()))


static func single_level(path: String) -> RunSession:
	return RunSession.new(Mode.SINGLE_LEVEL, PackedStringArray([path]))


static func editor_run(path: String) -> RunSession:
	return RunSession.new(Mode.EDITOR, LevelCatalog.route_from(path))


static func from_save(data: Dictionary) -> RunSession:
	var session := RunSession.new(data.mode, data.route)
	session.record = RunRecord.from_save(data.record)
	session.clock.time = data.clock.time
	session.clock.level_start = data.clock.level_start
	session._unranked_reason = data.unranked_reason
	session._dice = data.dice
	return session


func to_save() -> Dictionary:
	return {
		"mode": mode,
		"route": route,
		"record": record.to_save(),
		"clock": {"time": clock.time, "level_start": clock.level_start},
		"unranked_reason": _unranked_reason,
		"dice": _dice,
	}


func dice_for(path: String) -> int:
	return hash([_dice, path])


func first_level() -> String:
	return route[0]


func restarted() -> RunSession:
	return RunSession.new(mode, route)


func is_ranked() -> bool:
	return _unranked_reason == ""


func unranked_reason() -> String:
	return _unranked_reason


func mark_unranked(reason: String) -> void:
	if is_ranked():
		_unranked_reason = reason


## a single level has no whole-run time and ends back in the menu
func has_run_time() -> bool:
	return mode != Mode.SINGLE_LEVEL


func ranks_run_time() -> bool:
	return mode == Mode.FULL_RUN and is_ranked()


func unlocks_levels() -> bool:
	return mode != Mode.EDITOR


func is_finished() -> bool:
	return not record.levels.is_empty() and next_level_after(record.levels[-1].path) == ""


func next_level_after(path: String) -> String:
	var index := route.find(path)
	return route[index + 1] if index >= 0 and index + 1 < route.size() else ""


func _to_string() -> String:
	var kind: String = Mode.find_key(mode).to_lower().replace("_", " ")
	return kind + (", ranked" if is_ranked() else ", unranked: " + _unranked_reason)
