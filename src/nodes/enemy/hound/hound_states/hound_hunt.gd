class_name HoundHunt
extends EnemyMove

const REPLAN_TICKS := 12
const URGENT_TICKS := 3
const SWITCH_MARGIN := 0.3
const PROWL_DEADBAND := 3
const LEAD_STICKINESS := 0.35
const FLANK_RELEASE := 88.0
const FLANK_LEVEL := 24.0
const FLANK_REGROUP := 220.0
const DETOUR_REACH := Vector2i(3, 3)
const FLANK_DISTANCES: Array[int] = [5, 10, 4, 8, 3, 7]
const MOVING_SPEED := 40.0
const HEADING_SLACK := 4.0
const SKID_SPEED := 90.0
const SKID_DECEL := 1500.0
const SPACING := 14.0
const SPACING_SLOWDOWN := 0.8

var unreachable := false
var skidding := false

var _tick := 0
var _next_plan_tick := 0
var _last_plan_tick := -1000
var _holding := false
var _windup_ticks := 0
var _player_was_on_floor := true
var _released := false
var _release_side := 1
var _graph_version := -1


func _ready() -> void:
	navigation_finished.connect(_on_route_done)
	navigation_failed.connect(_on_route_done)


func _enter() -> void:
	_released = false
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
		_start_skid(hound, moving_before, on_floor)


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
		direct = _closest_route(finder, profile, spot)
	hound.pack_eta = direct.duration() if reachable else INF
	hound.pack_eta_frame = Engine.get_physics_frames()
	var chosen := direct
	var goal := spot
	if reachable:
		var flank := _flank_cell(hound, finder, profile, direct.goal_cell, player)
		if flank != Pathfinder.NO_CELL and flank != direct.goal_cell:
			var flank_goal := finder.standing_position(profile, flank)
			var flank_route := finder.find_route(profile, hound.global_position, flank_goal, false)
			if flank_route.found() and _passes(hound, flank_route, player):
				flank_route = _detour(hound, finder, profile, flank, direct.goal_cell, player)
			if flank_route != null and flank_route.found():
				chosen = flank_route
				goal = flank_route.end_position
	else:
		hound.pack_rank = 0
		if chosen.found():
			chosen = _spread(hound, finder, profile, chosen, spot)
			goal = chosen.end_position
	if chosen.found():
		_consider(hound, finder, profile, chosen, goal, reachable)
	hound.pack_goal = route.end_cell if route != null else _standing_cell()
	var spent := Time.get_ticks_usec() - started
	hound.plan_count += 1
	hound.plan_usec += spent
	hound.plan_worst_usec = maxi(hound.plan_worst_usec, spent)


func _spread(hound: Hound, finder: Pathfinder, profile: MovementProfile, chosen: NavRoute, spot: Vector2) -> NavRoute:
	var mates := hound.pack_mates()
	if mates.is_empty():
		return chosen
	var graph := finder.graph_for(profile)
	var player_cell := finder.tile_map.local_to_map(finder.tile_map.to_local(spot))
	var fallback := _sign(hound.global_position.x - spot.x)
	var cell := _free_cell(graph, mates, chosen.end_cell, player_cell, fallback if fallback != 0 else 1)
	if cell == chosen.end_cell:
		return chosen
	var spread := finder.find_route(profile, hound.global_position, finder.standing_position(profile, cell), false)
	return spread if spread.found() else chosen


func _closest_route(finder: Pathfinder, profile: MovementProfile, spot: Vector2) -> NavRoute:
	var none := NavRoute.new()
	none.status = NavRoute.Status.NO_GOAL
	var graph := finder.graph_for(profile)
	if graph == null:
		return none
	var start := graph.node_at(finder.standing_cell(profile, host.global_position))
	if start < 0:
		return none
	var cell := finder.tile_map.local_to_map(finder.tile_map.to_local(spot))
	var closest := graph.node_cell[graph.closest_reachable(start, cell)]
	return finder.find_route(profile, host.global_position, finder.standing_position(profile, closest), false)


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
	route = chosen
	_destination = goal
	_allow_partial = partial
	unreachable = partial
	_step_index = 0
	_launched = false
	_was_airborne = false
	_replan_requested = false
	_replans_left = MAX_REPLANS
	_holding = false
	_windup_ticks = 0
	last_failure = ""
	_reset_progress()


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


func _flank_cell(hound: Hound, finder: Pathfinder, profile: MovementProfile, player_cell: Vector2i,
		player: Player) -> Vector2i:
	var mates := hound.pack_mates()
	if mates.is_empty():
		hound.pack_rank = 0
		return Pathfinder.NO_CELL
	var rank := _rank(hound, mates)
	hound.pack_rank = rank
	if rank == 0:
		return Pathfinder.NO_CELL
	var graph := finder.graph_for(profile)
	var player_x := player.global_position.x
	var my_side := _sign(hound.global_position.x - player_x)
	var index := rank - 1
	var fallback := my_side if my_side != 0 else 1
	var offset := hound.global_position - player.global_position
	if _released and offset.length() > FLANK_REGROUP:
		_released = false
	if not _released and ((absf(offset.y) < FLANK_LEVEL and offset.length() <= FLANK_RELEASE)
			or _standing_cell() == hound.pack_goal):
		_released = true
		_release_side = fallback
	if _released:
		return _free_cell(graph, mates, _along(graph, player_cell, _release_side, 1 + 2 * index, true), player_cell,
				_release_side)
	var lead := _lead(mates)
	var lead_side := _sign(lead.global_position.x - player_x) if lead != null else 0
	if lead_side == 0 and lead != null:
		lead_side = -lead.facing
	var moving := _sign(player.velocity.x) if absf(player.velocity.x) > MOVING_SPEED else 0
	var primary := moving
	if primary == 0:
		primary = -lead_side if lead_side != 0 else (-my_side if my_side != 0 else 1)
	var side := primary if int(index / 2.0) % 2 == 0 else -primary
	return _free_cell(graph, mates, _along(graph, player_cell, side, FLANK_DISTANCES[index % FLANK_DISTANCES.size()],
			true), player_cell, side)


func _rank(hound: Hound, mates: Array[Hound]) -> int:
	var mine := _score(hound)
	var rank := 0
	for mate in mates:
		var theirs := _score(mate)
		if theirs < mine or (theirs == mine and mate.comes_before(hound)):
			rank += 1
	return rank


func _score(hound: Hound) -> float:
	var age := (Engine.get_physics_frames() - hound.pack_eta_frame) / float(Engine.physics_ticks_per_second)
	return maxf(hound.pack_eta - age, 0.0) - (LEAD_STICKINESS if hound.pack_rank == 0 else 0.0)


func _lead(mates: Array[Hound]) -> Hound:
	var best: Hound = null
	for mate in mates:
		if best == null or _score(mate) < _score(best) or (_score(mate) == _score(best) and mate.comes_before(best)):
			best = mate
	return best


func _passes(hound: Hound, chosen: NavRoute, player: Player) -> bool:
	var body := hound.player_body(player).grow(4.0)
	var at := hound.global_position
	for step in chosen.steps:
		if step.type == NavStep.Type.WALK:
			var low := minf(at.x, step.target.x)
			var high := maxf(at.x, step.target.x)
			if at.y >= body.position.y and at.y <= body.end.y and high >= body.position.x and low <= body.end.x:
				return true
		else:
			for point in step.arc(chosen.profile):
				if body.has_point(point):
					return true
		at = step.target
	return false


func _detour(hound: Hound, finder: Pathfinder, profile: MovementProfile, flank: Vector2i, player_cell: Vector2i,
		player: Player) -> NavRoute:
	var graph := finder.graph_for(profile)
	var start := graph.node_at(_standing_cell())
	var side := _sign(flank.x - player_cell.x)
	if start < 0 or side == 0:
		return null
	var node := graph.closest_reachable(start, flank + Vector2i(side * DETOUR_REACH.x, DETOUR_REACH.y))
	if node < 0:
		return null
	var cell := graph.node_cell[node]
	if (cell.x - player_cell.x) * side <= 0:
		return null
	var detour := finder.find_route(profile, hound.global_position, finder.standing_position(profile, cell), false)
	return null if not detour.found() or _passes(hound, detour, player) else detour


func _along(graph: PlatformGraph, from: Vector2i, side: int, distance: int, either_way: bool) -> Vector2i:
	var cell := from
	for i in distance:
		if not graph.is_standable(cell + Vector2i(side, 0)):
			break
		cell += Vector2i(side, 0)
	if cell == from and either_way:
		return _along(graph, from, -side, distance, false)
	return cell


func _free_cell(graph: PlatformGraph, mates: Array[Hound], cell: Vector2i, player_cell: Vector2i,
		fallback: int) -> Vector2i:
	var side := _sign(cell.x - player_cell.x)
	if side == 0:
		side = fallback
	for attempt in 3:
		var taken := false
		for mate in mates:
			if mate.pack_goal == cell:
				taken = true
				break
		if not taken or side == 0 or not graph.is_standable(cell + Vector2i(side, 0)):
			return cell
		cell += Vector2i(side, 0)
	return cell


func _sign(value: float) -> int:
	return 1 if value > 0.0 else (-1 if value < 0.0 else 0)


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
	var speed := hound._speed
	hound._speed = speed * _spacing(hound)
	follow_route(delta)
	hound._speed = speed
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


func _start_skid(hound: Hound, before: float, on_floor: bool) -> void:
	if not on_floor or _launched or absf(before) < SKID_SPEED:
		return
	if signf(hound.velocity.x) != -signf(before):
		return
	skidding = true
	hound.velocity.x = before
	_skid(get_physics_process_delta_time(), on_floor)


func _skid(delta: float, on_floor: bool) -> void:
	var hound := host as Hound
	var speed := move_toward(hound.velocity.x, 0.0, SKID_DECEL * delta)
	if not on_floor or edge_ahead(hound, signf(hound.velocity.x), absf(speed) * delta):
		speed = 0.0
	hound.velocity.x = speed
	if speed == 0.0:
		skidding = false
		_next_plan_tick = mini(_next_plan_tick, _tick + 1)


func edge_ahead(hound: Hound, direction: float, step: float) -> bool:
	var finder: Pathfinder = hound._path_finder
	var profile := hound.get_movement_profile()
	var graph := finder.graph_for(profile)
	if graph == null:
		return true
	var probe := hound.global_position + Vector2(direction * (step + 1.0), 0.0)
	return not graph.is_standable(finder.standing_cell(profile, probe))
