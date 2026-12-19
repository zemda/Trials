class_name HoundPackPlanner
extends RefCounted

const LEAD_STICKINESS := 0.35
const FLANK_RELEASE := 88.0
const FLANK_LEVEL := 24.0
const FLANK_REGROUP := 220.0
const DETOUR_REACH := Vector2i(3, 3)
const FLANK_DISTANCES: Array[int] = [5, 10, 4, 8, 3, 7]
const MOVING_SPEED := 40.0

var _released := false
var _release_side := 1


func reset() -> void:
	_released = false


func closest_route(hound: Hound, finder: Pathfinder, profile: MovementProfile, spot: Vector2) -> NavRoute:
	var none := NavRoute.new()
	none.status = NavRoute.Status.NO_GOAL
	var graph := finder.graph_for(profile)
	if graph == null:
		return none
	var start := graph.node_at(finder.standing_cell(profile, hound.global_position))
	if start < 0:
		return none
	var cell := finder.tile_map.local_to_map(finder.tile_map.to_local(spot))
	var closest := graph.node_cell[graph.closest_reachable(start, cell)]
	return finder.find_route(profile, hound.global_position, finder.standing_position(profile, closest), false)


func spread(hound: Hound, finder: Pathfinder, profile: MovementProfile, chosen: NavRoute, spot: Vector2) -> NavRoute:
	var mates := hound.pack_mates()
	if mates.is_empty():
		return chosen
	var graph := finder.graph_for(profile)
	var player_cell := finder.tile_map.local_to_map(finder.tile_map.to_local(spot))
	var fallback := _sign(hound.global_position.x - spot.x)
	var cell := _free_cell(graph, mates, chosen.end_cell, player_cell, fallback if fallback != 0 else 1)
	if cell == chosen.end_cell:
		return chosen
	var spread_route := finder.find_route(profile, hound.global_position, finder.standing_position(profile, cell), false)
	return spread_route if spread_route.found() else chosen


func flank_route(hound: Hound, finder: Pathfinder, profile: MovementProfile, direct: NavRoute,
		player: Player) -> NavRoute:
	var flank := _flank_cell(hound, finder, profile, direct.goal_cell, player)
	if flank == Pathfinder.NO_CELL or flank == direct.goal_cell:
		return null
	var route := finder.find_route(profile, hound.global_position, finder.standing_position(profile, flank), false)
	if route.found() and _passes(hound, route, player):
		route = _detour(hound, finder, profile, flank, direct.goal_cell, player)
	return route if route != null and route.found() else null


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
	var here := finder.standing_cell(profile, hound.global_position)
	if not _released and ((absf(offset.y) < FLANK_LEVEL and offset.length() <= FLANK_RELEASE)
			or here == hound.pack_goal):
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
	var side := primary if ((index >> 1) & 1) == 0 else -primary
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
	var start := graph.node_at(finder.standing_cell(profile, hound.global_position))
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
	for _i in distance:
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
	for _attempt in 3:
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
