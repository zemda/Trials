class_name RunResults
extends RefCounted

var best := BestTimes.new()


func add_level(level: String, time: float) -> void:
	if not best.offer_level(level, time):
		return
	GameAnalytics.track_level_time(level, time, true)
	LeaderboardManager.submit_level_time.call_deferred(level, time)
	var all := total()
	if all.is_complete():
		LeaderboardManager.submit_total_time.call_deferred(all.time)


func add_run(time: float) -> bool:
	var is_best := best.offer_run(time)
	GameAnalytics.track_game_completed(time, is_best)
	LeaderboardManager.submit_game_time.call_deferred(time)
	return is_best


func total() -> TotalTime:
	return TotalTime.of_bests(best.level)
