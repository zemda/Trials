extends Node

const GAME_COMPLETION_LEADERBOARD = "game_completion_time"
const TOTAL_LEADERBOARD = "total_sum_of_bests"

## fires before talo is asked, so offline runs show what would be sent
signal entry_submitted(leaderboard_name: String, time_seconds: float)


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
