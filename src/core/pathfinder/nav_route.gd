class_name NavRoute
extends RefCounted
## Result of Pathfinder.find_route(): a list of steps from where the body stands
## to the goal cell, or the reason there is none.

enum Status {
	OK, ## steps lead to goal_cell
	PARTIAL, ## goal_cell is unreachable; steps lead to the reachable cell closest to it
	NOT_READY, ## the navigation graph for this movement profile is still being built
	NO_START, ## the body does not stand on (or above) a cell the graph knows
	NO_GOAL, ## no standable cell near the requested position
	UNREACHABLE, ## goal_cell exists but cannot be reached (partial routes not requested)
}

var status: Status = Status.OK
var steps: Array[NavStep] = []
var profile: MovementProfile
## Cell the route starts from and its standing position.
var start_cell := Vector2i.ZERO
var start_position := Vector2.ZERO
## Cell the requested position was snapped to.
var goal_cell := Vector2i.ZERO
## Cell the route really ends on (goal_cell unless PARTIAL) and its standing position.
var end_cell := Vector2i.ZERO
var end_position := Vector2.ZERO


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
