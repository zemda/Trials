extends Node

const GAME_COMPLETION_LEADERBOARD = "game_completion_time"
const TOTAL_LEADERBOARD = "total_sum_of_bests"

## fires before talo is asked, so offline runs show what would be sent
signal entry_submitted(leaderboard_name: String, time_seconds: float)


func _ready() -> void:
	if not RunEnv.is_offline():
		# deferred since talo stores the session token after the signal
		Talo.players.identified.connect(_ensure_all_leaderboards_exist.unbind(1), CONNECT_DEFERRED | CONNECT_ONE_SHOT)


func _ensure_all_leaderboards_exist() -> void:
	for leaderboard in get_all_leaderboards():
		var res := await Talo.leaderboards.get_entries(leaderboard["id"], 0)
		if res == null:
			if await Talo.is_offline():
				return
		elif res.entries.is_empty():
			await Talo.leaderboards.add_entry(leaderboard["id"], 999999.0)


func submit_level_time(level_path: String, time_seconds: float) -> void:
	var level := LevelCatalog.find(level_path)
	if level == null or not GameManager.session.is_ranked():
		return
	await _submit(level.board, time_seconds)


func submit_total_time(time_seconds: float) -> void:
	if not GameManager.session.is_ranked():
		return
	await _submit(TOTAL_LEADERBOARD, time_seconds)


func submit_game_time(time_seconds: float) -> void:
	if not GameManager.session.ranks_run_time():
		return
	await _submit(GAME_COMPLETION_LEADERBOARD, time_seconds)


func _submit(leaderboard_name: String, time_seconds: float) -> void:
	entry_submitted.emit(leaderboard_name, time_seconds)
	if Talo.identity_check(false) != OK:
		return
	await Talo.leaderboards.add_entry(leaderboard_name, time_seconds)


func get_all_leaderboards() -> Array:
	var leaderboards := [
		{"name": "Total Time", "id": TOTAL_LEADERBOARD},
		{"name": "Game Completion Times", "id": GAME_COMPLETION_LEADERBOARD},
	]
	for level in LevelCatalog.levels:
		leaderboards.append({"name": level.title, "id": level.board})
	return leaderboards
