extends Node

const GAME_COMPLETION_LEADERBOARD = "game_completion_time"
const TOTAL_LEADERBOARD = "total_sum_of_bests"

signal leaderboard_updated(leaderboard_name)
## fires before talo is asked, so offline runs show what would be sent
signal entry_submitted(leaderboard_name: String, time_seconds: float)


func _ready():
	var init_timer = Timer.new()
	init_timer.wait_time = 1.5
	init_timer.one_shot = true
	init_timer.timeout.connect(_on_init_timer_timeout)
	add_child(init_timer)
	init_timer.start()


func _on_init_timer_timeout():
	if RunEnv.is_offline():
		return

	if Talo.identity_check() == OK:
		call_deferred("_ensure_all_leaderboards_exist")


func _ensure_all_leaderboards_exist() -> void:
	for leaderboard in get_all_leaderboards():
		_create_leaderboard_if_not_exists(leaderboard["id"])


func _create_leaderboard_if_not_exists(leaderboard_name: String) -> void:
	var res = await Talo.leaderboards.get_entries(leaderboard_name, 0)
	if res and res.entries.size() == 0:
		var dummy_score = 999999.0
		await Talo.leaderboards.add_entry(leaderboard_name, dummy_score)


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
	leaderboard_updated.emit(leaderboard_name)


func get_all_leaderboards() -> Array:
	var leaderboards := [
		{"name": "Total Time", "id": TOTAL_LEADERBOARD},
		{"name": "Game Completion Times", "id": GAME_COMPLETION_LEADERBOARD},
	]
	for level in LevelCatalog.levels:
		leaderboards.append({"name": level.title, "id": level.board})
	return leaderboards
