class_name NavRoute
extends RefCounted

enum Status {
	OK,
	PARTIAL,
	NOT_READY,
	NO_START,
	NO_GOAL,
	UNREACHABLE,
}

var status: Status = Status.OK
var steps: Array[NavStep] = []
var profile: MovementProfile
var start_cell := Vector2i.ZERO
var start_position := Vector2.ZERO
var goal_cell := Vector2i.ZERO
var end_cell := Vector2i.ZERO
var end_position := Vector2.ZERO
var graph_version := -1
var checked_version := -1


func found() -> bool:
	return status == Status.OK or status == Status.PARTIAL


func is_partial() -> bool:
	return status == Status.PARTIAL


func duration() -> float:
	var total := 0.0
	for step in steps:
		total += step.duration
	return total


func flight_count() -> int:
	var count := 0
	for step in steps:
		if step.is_flight():
			count += 1
	return count


func _to_string() -> String:
	var parts: Array[String] = []
	for step in steps:
		parts.append("%s %s->%s" % [NavStep.Type.keys()[step.type], step.from_cell, step.to_cell])
	return "NavRoute(%s %s->%s: %s)" % [Status.keys()[status], start_cell, end_cell, ", ".join(parts)]
