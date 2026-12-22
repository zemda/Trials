class_name HoundHunt
extends EnemyMove

const REPLAN_TICKS := 12
const URGENT_TICKS := 3
const SWITCH_MARGIN := 0.3
const PROWL_DEADBAND := 3
const HEADING_SLACK := 4.0
const SKID_SPEED := 90.0
const SKID_DECEL := 1500.0
const SPACING := 14.0
const SPACING_SLOWDOWN := 0.8
## a jump that starts no further behind it than this is no reason to turn (px)
const STEPS_BACK := 36.0

var unreachable := false
var skidding := false

var _tick := 0
var _next_plan_tick := 0
var _last_plan_tick := -1000
var _holding := false
var _windup_ticks := 0
var _player_was_on_floor := true
var _planner := HoundPackPlanner.new()
var _graph_version := -1


func _ready() -> void:
	navigation_finished.connect(_on_route_done)
	navigation_failed.connect(_on_route_done)


func _enter() -> void:
	_planner.reset()
	_last_plan_tick = -1000
	_next_plan_tick = _tick
	_holding = false
	_windup_ticks = 0
	skidding = false


func _exit() -> void:
	stop_navigation()
	unreachable = false
	skidding = false
	_windup_ticks = 0


func windup_progress() -> float:
	var total := _windup_total()
	return float(_windup_ticks) / total if total > 0 and _windup_ticks > 0 else 0.0


func progress() -> float:
	return windup_progress()


func update(delta: float) -> void:
	var hound := host as Hound
	_tick += 1
	var player := hound.target()
	var on_floor := hound.is_on_floor()
	if player == null:
		if on_floor:
			hound.velocity.x = 0.0
	elif skidding:
		_skid(delta, on_floor)
	else:
		var moving_before := hound.velocity.x
		var player_on_floor := hound.player_on_floor(player)
		if player_on_floor != _player_was_on_floor:
			_player_was_on_floor = player_on_floor
			_next_plan_tick = mini(_next_plan_tick, _tick)
		if on_floor and not _launched and _plan_due() and Hound.claim_plan_slot():
			_replan(hound, player)
		_follow(hound, delta, on_floor)
		_start_skid(hound, moving_before, on_floor, delta)


func _transition() -> int:
	var hound := host as Hound
	if not _launched and not skidding and hound.can_lunge():
		return states.CROUCH
	return states.NONE


func _plan() -> bool:
	var planned := super._plan()
	if planned:
		host._path_finder.hide_route(host)
	return planned


func _on_route_done() -> void:
	_last_plan_tick = -1000
	_next_plan_tick = mini(_next_plan_tick, _tick + 1)


func _plan_due() -> bool:
	if route == null and not _holding:
		return _tick - _last_plan_tick >= URGENT_TICKS
	if host._path_finder.graph_version(host.get_movement_profile()) != _graph_version:
		return true
	return _tick >= _next_plan_tick


func _replan(hound: Hound, player: Player) -> void:
	var started := Time.get_ticks_usec()
	_last_plan_tick = _tick
	_next_plan_tick = _tick + REPLAN_TICKS
	var finder: Pathfinder = hound._path_finder
	var profile := hound.get_movement_profile()
	_graph_version = finder.graph_version(profile)
	if not route_holds():
		cut_count += 1
		stop_navigation()
	var spot := hound.predicted_player_spot()
	var direct := finder.find_route(profile, hound.global_position, spot, true)
	var reachable := direct.status == NavRoute.Status.OK
	if direct.status == NavRoute.Status.NO_GOAL:
		direct = _planner.closest_route(hound, finder, profile, spot)
	hound.pack_eta = direct.duration() if reachable else INF
	hound.pack_eta_frame = Engine.get_physics_frames()
	var chosen := direct
	var goal := spot
	if reachable:
		var flank := _planner.flank_route(hound, finder, profile, direct, player)
		if flank != null:
			chosen = flank
			goal = flank.end_position
	else:
		hound.pack_rank = 0
		if chosen.found():
			chosen = _planner.spread(hound, finder, profile, chosen, spot)
			goal = chosen.end_position
	if chosen.found():
		_consider(hound, finder, profile, chosen, goal, reachable)
	hound.pack_goal = route.end_cell if route != null else _standing_cell()
	var spent := Time.get_ticks_usec() - started
	hound.plan_count += 1
	hound.plan_usec += spent
	hound.plan_worst_usec = maxi(hound.plan_worst_usec, spent)


func _consider(_hound: Hound, finder: Pathfinder, profile: MovementProfile, chosen: NavRoute, goal: Vector2,
		reachable: bool) -> void:
	var here := _standing_cell()
	if not reachable:
		var current_end := route.end_cell if route != null else here
		if (route == null or unreachable) and _near(current_end, chosen.end_cell, PROWL_DEADBAND):
			_holding = route == null
			unreachable = true
			return
	if chosen.steps.is_empty() and chosen.end_cell == here and route == null:
		_holding = true
		unreachable = not reachable
		return
	if route != null and unreachable == not reachable and chosen.end_cell == route.end_cell:
		return
	if route != null and reachable and not unreachable and _reverses(chosen):
		if chosen.duration() > _keep_cost(finder, profile, goal) - SWITCH_MARGIN:
			return
	_adopt(chosen, goal, not reachable)


func _adopt(chosen: NavRoute, goal: Vector2, partial: bool) -> void:
	adopt_route(chosen, goal, partial)
	unreachable = partial
	_holding = false
	_windup_ticks = 0


func _near(a: Vector2i, b: Vector2i, cells: int) -> bool:
	return absi(a.x - b.x) <= cells and absi(a.y - b.y) <= cells


func _reverses(chosen: NavRoute) -> bool:
	var now := _heading(route, _step_index)
	var fresh := _heading(chosen, 0)
	return now != 0 and fresh != 0 and now != fresh


func _heading(of: NavRoute, from_step: int) -> int:
	var x: float = host.global_position.x
	for index in range(from_step, of.steps.size()):
		var step := of.steps[index]
		var aim := step.target.x if step.type == NavStep.Type.WALK else step.launch_position.x
		if absf(aim - x) > HEADING_SLACK:
			return 1 if aim > x else -1
		if step.is_flight() and step.launch_velocity.x != 0.0:
			return 1 if step.launch_velocity.x > 0.0 else -1
		x = step.target.x
	if absf(of.end_position.x - x) > HEADING_SLACK:
		return 1 if of.end_position.x > x else -1
	return 0


func _keep_cost(finder: Pathfinder, profile: MovementProfile, goal: Vector2) -> float:
	var remaining := 0.0
	var x: float = host.global_position.x
	for index in range(_step_index, route.steps.size()):
		var step := route.steps[index]
		if index == _step_index and step.type == NavStep.Type.WALK:
			remaining += absf(step.target.x - x) / profile.run_speed
		else:
			remaining += step.duration
	var goal_cell := finder.goal_cell_for(profile, goal)
	if goal_cell == route.end_cell:
		return remaining
	var extension := finder.find_route(profile, route.end_position, goal, false)
	return remaining + extension.duration() if extension.found() else INF


func _follow(hound: Hound, delta: float, on_floor: bool) -> void:
	if route == null:
		if on_floor:
			hound.velocity.x = 0.0
		return
	if not _launched and on_floor and _at_jump(hound.global_position.x):
		if _windup_ticks < _windup_total():
			_windup_ticks += 1
			hound.velocity.x = 0.0
			return
	else:
		_windup_ticks = 0
	speed_scale = _spacing(hound)
	follow_route(delta)
	if _launched:
		_windup_ticks = 0


func _at_jump(x: float) -> bool:
	var index := _step_index
	while index < route.steps.size() and route.steps[index].type == NavStep.Type.WALK \
			and absf(route.steps[index].target.x - x) <= ARRIVE_EPSILON:
		index += 1
	return index < route.steps.size() and route.steps[index].type == NavStep.Type.JUMP \
			and absf(route.steps[index].launch_position.x - x) <= ARRIVE_EPSILON


func _windup_total() -> int:
	return roundi((host as Hound).jump_windup * Engine.physics_ticks_per_second)


func _spacing(hound: Hound) -> float:
	var direction := signf(hound.velocity.x)
	if direction == 0.0:
		return 1.0
	for node in hound.get_tree().get_nodes_in_group(Hound.GROUP):
		var other := node as Hound
		if other == null or other == hound or other.is_asleep():
			continue
		var ahead := (other.global_position.x - hound.global_position.x) * direction
		if ahead > 0.0 and ahead < SPACING and absf(other.global_position.y - hound.global_position.y) < 4.0 \
				and signf(other.velocity.x) == direction:
			return SPACING_SLOWDOWN
	return 1.0


func _start_skid(hound: Hound, before: float, on_floor: bool, delta: float) -> void:
	if not on_floor or _launched or absf(before) < SKID_SPEED:
		return
	if signf(hound.velocity.x) != -signf(before):
		return
	skidding = true
	hound.velocity.x = before
	_skid(delta, on_floor)


func _skid(delta: float, on_floor: bool) -> void:
	var hound := host as Hound
	var speed := HoundSkid.slow(hound, SKID_DECEL, delta) if on_floor else 0.0
	hound.velocity.x = speed
	if speed == 0.0:
		skidding = false
		_next_plan_tick = mini(_next_plan_tick, _tick + 1)


func step_index() -> int:
	return _step_index


func is_launched() -> bool:
	return _launched


func flight_ticks() -> int:
	return _flight_ticks


func destination() -> Vector2:
	return _destination


## the jump it is in the middle of, gathers for, or only steps back for while it faces its way. null without one
func jump_at_hand(faces: float) -> NavStep:
	if route == null or skidding:
		return null
	for index in range(_step_index, route.steps.size()):
		var step := route.steps[index]
		if step.is_flight():
			var way: float = (step.launch_position.x - host.global_position.x) * faces
			var back := way < 0.0 and way > -STEPS_BACK and step.launch_velocity.x * faces > 0.0
			return step if _launched or _windup_ticks > 0 or back else null
	return null
