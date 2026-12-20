class_name TotalTime
extends RefCounted

var time := 0.0
var counted := 0
var of := 0


static func of_bests(best_of: Callable) -> TotalTime:
	var total := TotalTime.new()
	total.of = LevelCatalog.levels.size()
	for level in LevelCatalog.levels:
		var best: float = best_of.call(level.path)
		if best > 0.0:
			total.time += best
			total.counted += 1
	return total


func is_complete() -> bool:
	return of > 0 and counted == of


func describe() -> String:
	if is_complete():
		return TimeFormat.clock(time)
	return "%s  %d / %d levels" % [TimeFormat.best(time), counted, of]
