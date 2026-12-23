class_name RunSession
extends RefCounted

enum Mode { FULL_RUN, SINGLE_LEVEL, EDITOR }

const EDITOR_REASON := "editor run"

var mode: Mode
var route: PackedStringArray
var record := RunRecord.new()
var clock := RunClock.new()
var tries := TryBook.new()
## ability flags the player brings into the next act
var carried := 0
## what an act leaves for a later one of its level
var keepsakes := {}
## what is left of the epilogue is left out
var leaves_epilogue := false
## every level of the run draws its luck from this
var _dice := randi()
var _unranked_reason := ""


func _init(run_mode: Mode, scenes: PackedStringArray) -> void:
	mode = run_mode
	route = scenes
	if mode == Mode.EDITOR:
		_unranked_reason = EDITOR_REASON


static func full_run() -> RunSession:
	return RunSession.new(Mode.FULL_RUN, LevelCatalog.scenes())


static func single_level(scene: String) -> RunSession:
	return RunSession.new(Mode.SINGLE_LEVEL, LevelCatalog.find(scene).scenes())


static func editor_run(scene: String) -> RunSession:
	return RunSession.new(Mode.EDITOR, LevelCatalog.route_from(scene))


static func from_save(data: Dictionary) -> RunSession:
	var session := RunSession.new(data.mode, data.route)
	session.record = RunRecord.from_save(data.record)
	session.clock.time = data.clock.time
	session.clock.level_start = data.clock.level_start
	session.tries = TryBook.from_save(data.tries)
	session.carried = data.carried
	session.keepsakes = data.keepsakes
	session._unranked_reason = data.unranked_reason
	session._dice = data.dice
	return session


func to_save() -> Dictionary:
	return {
		"mode": mode,
		"route": route,
		"record": record.to_save(),
		"clock": {"time": clock.time, "level_start": clock.level_start},
		"tries": tries.to_save(),
		"carried": carried,
		"keepsakes": keepsakes,
		"unranked_reason": _unranked_reason,
		"dice": _dice,
	}


func dice_for(path: String) -> int:
	return hash([_dice, path])


func first_scene() -> String:
	return route[0]


func finish_level(level: String, best: float, best_run: float) -> void:
	record.add_level(level, clock.level_time(), best)
	record.set_run_time(clock.time, best_run)
	clock.start_level()
	tries = TryBook.new()
	carried = 0
	keepsakes.clear()
	leaves_epilogue = false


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
	return has_finished(route[-1])


## whether the level of this scene has its result, only its epilogue is still walked then
func has_finished(scene: String) -> bool:
	return not record.levels.is_empty() and record.levels[-1].path == LevelCatalog.level_of(scene)


func next_scene(scene: String) -> String:
	var index := route.find(scene)
	if index < 0:
		return ""
	index += 1
	while leaves_epilogue and index < route.size() and LevelCatalog.is_epilogue(route[index]):
		index += 1
	return route[index] if index < route.size() else ""


func has_next_act(scene: String) -> bool:
	return stays_in_level(scene) and not LevelCatalog.is_epilogue(next_scene(scene))


func stays_in_level(scene: String) -> bool:
	var next := next_scene(scene)
	return next != "" and LevelCatalog.level_of(next) == LevelCatalog.level_of(scene)


func _to_string() -> String:
	var kind: String = Mode.find_key(mode).to_lower().replace("_", " ")
	return kind + (", ranked" if is_ranked() else ", unranked: " + _unranked_reason)
