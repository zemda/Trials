class_name RunClock
extends RefCounted

var time := 0.0
var level_start := 0.0


func start_level() -> void:
	level_start = time


func level_time() -> float:
	return time - level_start
