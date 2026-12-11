class_name EnemyMove
extends FSMState
## Route follower; every enemy state that walks somewhere extends it.
##
## API for states (and new enemy types):
##   move_to(destination, allow_partial := false) -> bool
##       Plans from where the host stands to the standable cell at (or nearest to)
##       destination and starts following. True when a route was found; with
##       allow_partial a route to the reachable cell closest to an unreachable
##       goal counts too (chasers use it to close in).
##   update_destination(destination, allow_partial := true) -> bool
##       For calling on a timer while chasing: keeps the current route when the
##       goal cell did not change, otherwise behaves like move_to.
##   follow_route(delta)   call from update() every physics tick.
##   is_navigating() -> bool, stop_navigation(), route (NavRoute), last_failure.
##   Signals navigation_finished and navigation_failed.
##
## Walk steps run at the host's speed and stop exactly on the target. Jump and
## drop steps start from the planned cell centre with the planned velocity and
## hold the horizontal speed until touchdown, so the body flies the arc the
## planner checked (see JumpTrajectory). Nothing is replanned in the air. On the
## floor the follower replans when it lands off route, stops making progress or
## cannot launch, and gives up after MAX_REPLANS replans without finishing a step.
##
## This node's update() runs after the host's _physics_process (FSM is a child of
## the enemy), so it sees the result of this tick's move and sets the velocity
## the next move will use.

signal navigation_finished
signal navigation_failed

@export_range(1.00, 1000.0) var chasing_threshold: float = 130

const NO_TARGET: Vector2 = Vector2(-9999999, -9999999)
const MAX_REPLANS := 3
## Walking ends this close to the target x, in pixels.
const ARRIVE_EPSILON := 0.1
## Seconds without getting STUCK_PROGRESS pixels closer before replanning.
const STUCK_TIME := 0.5
const STUCK_PROGRESS := 1.0
## Ticks a drop may stay on the floor beyond its plan before it counts as blocked.
const LEAVE_GRACE_TICKS := 20

var route: NavRoute
var last_failure := ""
## Replans since this state was created; for tests and tuning.
var replan_count := 0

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

var _path_recalculation_timer: float = 0.0
var _path_recalculation_interval: float = 0.5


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
		# Mid-flight: finish the jump, then plan from where it lands.
		_replan_requested = true
		return true
	return _plan()


func update_destination(destination: Vector2, allow_partial := true) -> bool:
	if route != null and allow_partial == _allow_partial and host._path_finder != null:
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


## Stops navigating; also stops the body when it stands on the floor.
func _clear_path() -> void:
	stop_navigation()
	_destination = NO_TARGET
	if host.is_on_floor():
		host.velocity = Vector2.ZERO


func follow_route(delta: float) -> void:
	if route == null:
		return
	var on_floor: bool = host.is_on_floor()
	if _replan_requested and on_floor and not _launched:
		if not _plan():
			return
	# A step can end and the next one begin in the same tick (land, then launch).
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
		# Running down a slope or knocked off: keep heading, check on touchdown.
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
		# A drop is still walking off its ledge; a jump that is still down was blocked.
		if step.type == NavStep.Type.JUMP or _flight_ticks > step.ticks + LEAVE_GRACE_TICKS:
			_launched = false
			_request_replan("could not leave the floor")
		return false

	_launched = false
	var cell := _standing_cell()
	# A neighbour on the same floor is close enough: the next step walks from there.
	if cell == step.to_cell or (cell.y == step.to_cell.y and absi(cell.x - step.to_cell.x) == 1):
		return true
	_request_replan("landed on %s instead of %s" % [cell, step.to_cell])
	return false


## All steps done: settle on the goal cell's centre, then report arrival.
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
		# Right x on the wrong floor: something moved the body without it leaving the floor.
		_request_replan("ended on %s instead of %s" % [_standing_cell(), route.end_cell])
		return
	stop_navigation()
	navigation_finished.emit()


func _speed_towards(target_x: float, delta: float) -> float:
	# Full speed, but never past the target: the last tick covers exactly the gap.
	return clampf((target_x - host.global_position.x) / delta, -host._speed, host._speed)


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
