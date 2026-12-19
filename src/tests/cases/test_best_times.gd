extends TrialsTest

const FILE := "user://test_game_times.cfg"
const LEVEL := "res://levels/level01/Level01.tscn"


func test_only_a_faster_time_replaces_the_saved_one() -> void:
	DirAccess.remove_absolute(FILE)
	var times := BestTimes.new(FILE)
	check(times.level(LEVEL) == 0.0 and times.run() == 0.0, "a fresh file has no times")
	check(times.offer_level(LEVEL, 12.5), "the first time is kept")
	check(not times.offer_level(LEVEL, 13.0), "a slower time is kept")
	check(times.offer_level(LEVEL, 11.0), "a faster time is not kept")
	check(times.offer_run(70.0) and not times.offer_run(80.0), "run times do not follow the same rule")

	var reloaded := BestTimes.new(FILE)
	check(reloaded.level(LEVEL) == 11.0 and reloaded.run() == 70.0, "the times did not survive a reload")
	check(reloaded.level_times() == {LEVEL: 11.0}, "listed %s" % reloaded.level_times())

	reloaded.forget()
	check(not FileAccess.file_exists(FILE) and reloaded.level(LEVEL) == 0.0, "forgetting kept the times")
