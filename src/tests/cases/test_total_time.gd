extends TrialsTest

const FILE := "user://test_total_times.cfg"


func test_total_is_the_sum_of_bests_and_complete_only_with_every_level() -> void:
	var levels := LevelCatalog.levels
	var times := BestTimes.new(FILE)
	times.forget()
	var total := TotalTime.of_bests(times.level)
	check(total.time == 0.0 and total.counted == 0 and total.of == levels.size() and not total.is_complete(), "empty total")
	times.offer_level(levels[0].path, 10.0)
	times.offer_level(levels[1].path, 5.5)
	total = TotalTime.of_bests(times.level)
	check(is_equal_approx(total.time, 15.5) and total.counted == 2, "partial sum %s of %d" % [total.time, total.counted])
	check(not total.is_complete() and total.describe().ends_with("2 / %d levels" % levels.size()), total.describe())
	for level in levels:
		times.offer_level(level.path, 1.0)
	check(not times.offer_level(levels[0].path, 3.0), "a slower time replaced a best")
	total = TotalTime.of_bests(times.level)
	check(total.is_complete() and is_equal_approx(total.time, levels.size() * 1.0), "complete sum %s" % total.time)
	check(total.describe() == TimeFormat.clock(total.time), total.describe())
	times.forget()
