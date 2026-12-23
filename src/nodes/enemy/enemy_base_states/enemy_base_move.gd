class_name EnemyMove
extends FSMState
# update() runs after the host moved this tick and sets the velocity for its next move

signal navigation_finished
signal navigation_failed

const NO_TARGET: Vector2 = Vector2(-9999999, -9999999)
const MAX_REPLANS := 3
const ARRIVE_EPSILON := 0.1
const STUCK_TIME := 0.5
const STUCK_PROGRESS := 1.0
const LEAVE_GRACE_TICKS := 20

var route: NavRoute
var last_failure := ""
var replan_count := 0
var cut_count := 0
var speed_scale := 1.0

var _step_index := 0
var _launched := false
var _left_floor := false
var _flight_ticks := 0
var _was_airborne := false
var _destination: Vector2 = NO_TARGET
var _allow_partial := false
var _replans_left := MAX_REPLANS
var _replan_requested := false
var _stuck_time := 0.0
var _best_gap := INF


func is_navigating() -> bool:
	return route != null


func move_to(destination: Vector2, allow_partial := false) -> bool:
	if host.stay_in_place:
		last_failure = "stay_in_place"
		return false
	_destination = destination
	_allow_partial = allow_partial
	_replans_left = MAX_REPLANS
	last_failure = ""
	if _launched:
		_replan_requested = true
		return true
	return _plan()


func update_destination(destination: Vector2, allow_partial := true) -> bool:
	if route != null and allow_partial == _allow_partial and host._path_finder != null \
			and not host._path_finder.graph_changed_since(route):
		var goal: Vector2i = host._path_finder.goal_cell_for(host.get_movement_profile(), destination)
		if goal == route.goal_cell:
			_destination = destination
			return true
	return move_to(destination, allow_partial)


func stop_navigation() -> void:
	if route != null and host._path_finder != null:
		host._path_finder.hide_route(host)
	route = null
	_launched = false
	_replan_requested = false
	_was_airborne = false
	host.velocity.x = 0.0


func _clear_path() -> void:
	stop_navigation()
	_destination = NO_TARGET
	if host.is_on_floor():
		host.velocity = Vector2.ZERO


func follow_route(delta: float) -> void:
	if route == null or not is_instance_valid(host._path_finder):
		return
	var on_floor: bool = host.is_on_floor()
	if not _replan_requested and not route_holds():
		cut_count += 1
		_replan_requested = true
	if _replan_requested and on_floor and not _launched:
		if not _plan():
			return
	for i in 4:
		if route == null:
			return
		if _step_index >= route.steps.size():
			_follow_end(delta, on_floor)
			return
		var step := route.steps[_step_index]
		var done := _follow_walk(step, delta, on_floor) if step.type == NavStep.Type.WALK \
				else _follow_flight(step, delta, on_floor)
		if not done:
			return
		_step_index += 1
		_replans_left = MAX_REPLANS
		_reset_progress()


## False once the world changed under the rest of the route
func route_holds() -> bool:
	return route == null or host._path_finder == null or host._path_finder.route_holds(route, _step_index)


func adopt_route(chosen: NavRoute, goal: Vector2, partial: bool) -> void:
	route = chosen
	_destination = goal
	_allow_partial = partial
	_step_index = 0
	_launched = false
	_was_airborne = false
	_replan_requested = false
	_replans_left = MAX_REPLANS
	last_failure = ""
	_reset_progress()


func _plan() -> bool:
	_replan_requested = false
	_launched = false
	_was_airborne = false
	if host._path_finder == null:
		return _fail("no pathfinder")
	var planned: NavRoute = host._path_finder.find_route(host.get_movement_profile(),
			host.global_position, _destination, _allow_partial)
	if not planned.found():
		return _fail(NavRoute.Status.keys()[planned.status].to_lower())
	if planned.is_partial() and planned.steps.is_empty():
		return _fail("no closer cell reachable")
	route = planned
	_step_index = 0
	_reset_progress()
	host._path_finder.show_route(host, route)
	return true


func _fail(reason: String) -> bool:
	last_failure = reason
	var was_navigating := route != null
	stop_navigation()
	if was_navigating:
		navigation_failed.emit()
	return false


func _request_replan(reason: String) -> void:
	last_failure = reason
	host.velocity.x = 0.0
	if _replans_left <= 0:
		_fail("gave up: " + reason)
		return
	_replans_left -= 1
	replan_count += 1
	_replan_requested = true


func _follow_walk(step: NavStep, delta: float, on_floor: bool) -> bool:
	if not on_floor:
		_was_airborne = true
		host.velocity.x = _speed_towards(step.target.x, delta)
		return false
	if _was_airborne:
		_was_airborne = false
		if not step.cells.has(_standing_cell()):
			_request_replan("fell off the walk")
			return false
	var gap: float = step.target.x - host.global_position.x
	if absf(gap) <= ARRIVE_EPSILON:
		return true
	host.velocity.x = _speed_towards(step.target.x, delta)
	_track_progress(absf(gap), delta)
	return false


func _follow_flight(step: NavStep, delta: float, on_floor: bool) -> bool:
	if not _launched:
		if not on_floor:
			_was_airborne = true
			host.velocity.x = 0.0
			return false
		_was_airborne = false
		var gap: float = step.launch_position.x - host.global_position.x
		if absf(gap) > ARRIVE_EPSILON:
			host.velocity.x = _speed_towards(step.launch_position.x, delta)
			_track_progress(absf(gap), delta)
			return false
		if _standing_cell() != step.from_cell:
			_request_replan("not on the launch cell")
			return false
		host.velocity = step.launch_velocity
		_launched = true
		_left_floor = false
		_flight_ticks = 0
		return false

	_flight_ticks += 1
	host.velocity.x = step.launch_velocity.x
	if not on_floor:
		_left_floor = true
		return false
	if not _left_floor:
		if step.type == NavStep.Type.JUMP or _flight_ticks > step.ticks + LEAVE_GRACE_TICKS:
			_launched = false
			_request_replan("could not leave the floor")
		return false

	_launched = false
	var cell := _standing_cell()
	if cell == step.to_cell or (cell.y == step.to_cell.y and absi(cell.x - step.to_cell.x) == 1):
		return true
	_request_replan("landed on %s instead of %s" % [cell, step.to_cell])
	return false


func _follow_end(delta: float, on_floor: bool) -> void:
	if not on_floor:
		host.velocity.x = 0.0
		return
	var gap: float = route.end_position.x - host.global_position.x
	if absf(gap) > ARRIVE_EPSILON:
		host.velocity.x = _speed_towards(route.end_position.x, delta)
		_track_progress(absf(gap), delta)
		return
	if _standing_cell() != route.end_cell:
		_request_replan("ended on %s instead of %s" % [_standing_cell(), route.end_cell])
		return
	stop_navigation()
	navigation_finished.emit()


func _speed_towards(target_x: float, delta: float) -> float:
	return clampf((target_x - host.global_position.x) / delta, -host._speed * speed_scale, host._speed * speed_scale)


func _standing_cell() -> Vector2i:
	return host._path_finder.standing_cell(host.get_movement_profile(), host.global_position)


func _track_progress(gap: float, delta: float) -> void:
	if gap < _best_gap - STUCK_PROGRESS:
		_best_gap = gap
		_stuck_time = 0.0
		return
	_stuck_time += delta
	if _stuck_time > STUCK_TIME:
		_reset_progress()
		_request_replan("stuck")


func _reset_progress() -> void:
	_best_gap = INF
	_stuck_time = 0.0
