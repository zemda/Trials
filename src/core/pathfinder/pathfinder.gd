class_name Pathfinder
extends Node2D
## Platformer navigation for one TileMapLayer.
##
## Public API (used by EnemyMove; new enemy types should go through EnemyMove):
##   request_graph(profile)            start building the graph for a MovementProfile
##                                     (PathfinderManager.register_character does this).
##   is_ready_for(profile) -> bool     the graph is built and queries will answer.
##   find_route(profile, from, to, allow_partial := false) -> NavRoute
##       Route from the cell the body at `from` stands on (or falls onto) to the
##       standable cell at or nearest to `to`. See NavRoute.Status for failures;
##       with allow_partial an unreachable goal yields a route to the reachable
##       cell closest to it (status PARTIAL).
##   goal_cell_for(profile, to) -> Vector2i   the cell find_route would aim for.
##   standing_cell(profile, position) -> Vector2i   the cell a body there stands in.
##   show_route(owner, route) / hide_route(owner)   debug overlay (debug builds only).
##
## There is one PlatformGraph per distinct MovementProfile.graph_key(), built
## lazily on first request, on a worker thread unless build_in_background is off.
## Graphs are built from a snapshot of the tile map taken at the first request;
## call PathfinderManager.update_pathfinder() after changing the tile map.

signal graph_ready(graph_key: String)

const NO_CELL := Vector2i(-2147483648, -2147483648)

var tile_map: TileMapLayer
var debug_draw := true
var build_in_background := true

var _snapshot: TileSnapshot
var _graphs := {} # graph key -> PlatformGraph, finished
var _building := {} # graph key -> [PlatformGraph, WorkerThreadPool task id]
var _debug_routes := {} # owner instance id -> [WeakRef, NavRoute]


func _init(map: TileMapLayer = null) -> void:
	tile_map = map


func _ready() -> void:
	set_process(not _building.is_empty())


func _process(_delta: float) -> void:
	for key in _building.keys():
		var task: int = _building[key][1]
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			var graph: PlatformGraph = _building[key][0]
			_building.erase(key)
			_finish_graph(key, graph)
	if _building.is_empty():
		set_process(false)


func _exit_tree() -> void:
	# A running build only touches its own data, but the task must be collected.
	for key in _building:
		WorkerThreadPool.wait_for_task_completion(_building[key][1])
	_building.clear()


func request_graph(profile: MovementProfile) -> void:
	var key := profile.graph_key()
	if _graphs.has(key) or _building.has(key) or tile_map == null:
		return
	if _snapshot == null:
		_snapshot = TileSnapshot.from_tile_map(tile_map)
	var graph := PlatformGraph.new(profile.graph_profile(), _snapshot)
	if build_in_background:
		var task := WorkerThreadPool.add_task(graph.build, false, "Pathfinder graph " + key)
		_building[key] = [graph, task]
		set_process(true)
	else:
		graph.build()
		_finish_graph(key, graph)


func is_ready_for(profile: MovementProfile) -> bool:
	return _graphs.has(profile.graph_key())


## The finished graph for a profile, or null while it is missing or being built.
func graph_for(profile: MovementProfile) -> PlatformGraph:
	return _graphs.get(profile.graph_key())


func graphs() -> Array:
	return _graphs.values()


func find_route(profile: MovementProfile, from: Vector2, to: Vector2, allow_partial := false) -> NavRoute:
	var route := NavRoute.new()
	route.profile = profile
	var graph := graph_for(profile)
	if graph == null:
		request_graph(profile)
		graph = graph_for(profile)
	if graph == null:
		route.status = NavRoute.Status.NOT_READY
		return route

	var start := _start_node(graph, profile, from)
	if start < 0:
		route.status = NavRoute.Status.NO_START
		return route
	route.start_cell = graph.node_cell[start]
	route.start_position = standing_position(profile, route.start_cell)

	var goal_cell := graph.snap_goal(_cell_at(to))
	var goal := graph.node_at(goal_cell)
	if goal < 0:
		route.status = NavRoute.Status.NO_GOAL
		return route
	route.goal_cell = goal_cell

	var end := goal
	if graph.reachable_from(start)[goal] == 0:
		if not allow_partial:
			route.status = NavRoute.Status.UNREACHABLE
			return route
		end = graph.closest_reachable(start, goal_cell)
		route.status = NavRoute.Status.PARTIAL
	route.end_cell = graph.node_cell[end]
	route.end_position = standing_position(profile, route.end_cell)
	_fill_steps(route, graph, graph.find_edges(start, end))
	return route


func goal_cell_for(profile: MovementProfile, to: Vector2) -> Vector2i:
	var graph := graph_for(profile)
	if graph == null:
		return NO_CELL
	var cell := graph.snap_goal(_cell_at(to))
	return cell if graph.is_standable(cell) else NO_CELL


## The cell a body whose origin is at position stands in: the cell just above
## the bottom of its collision shape (bodies standing on a slope sink into the
## slope's cell, so that counts as the cell above it).
func standing_cell(profile: MovementProfile, position: Vector2) -> Vector2i:
	var local := tile_map.to_local(position)
	var cell := tile_map.local_to_map(Vector2(local.x, local.y + profile.origin_to_bottom() - 1.0))
	if _snapshot != null and _snapshot.is_blocked(cell):
		cell.y -= 1
	return cell


## Global position of a body's origin standing on the floor of cell, landing_x
## pixels right of the cell centre.
func standing_position(profile: MovementProfile, cell: Vector2i, landing_x := 0.0) -> Vector2:
	var center := tile_map.map_to_local(cell)
	var floor_y := center.y + tile_map.tile_set.tile_size.y * 0.5
	return tile_map.to_global(Vector2(center.x + landing_x, floor_y - profile.origin_to_bottom()))


func cell_center(cell: Vector2i) -> Vector2:
	return tile_map.to_global(tile_map.map_to_local(cell))


## Deprecated: the pre-graph API, kept so old scripts still compile. Returns the
## route as dictionaries {position, grid_pos, type}.
func find_path(start: Vector2, end: Vector2, _character_width: int = 1, _character_height: int = 2) -> Array:
	var profile := MovementProfile.new()
	var route := find_route(profile, start, end)
	var path := []
	for step in route.steps:
		path.append({"position": step.target, "grid_pos": step.to_cell,
				"type": "move" if step.type == NavStep.Type.WALK else "jump"})
	return path


#region Debug overlay

func show_route(owner: Object, route: NavRoute) -> void:
	if not OS.is_debug_build():
		return
	_debug_routes[owner.get_instance_id()] = [weakref(owner), route]
	queue_redraw()


func hide_route(owner: Object) -> void:
	if _debug_routes.erase(owner.get_instance_id()):
		queue_redraw()


func _draw() -> void:
	if not debug_draw or not OS.is_debug_build():
		return
	for id in _debug_routes.keys():
		var entry: Array = _debug_routes[id]
		if entry[0].get_ref() == null:
			_debug_routes.erase(id)
			continue
		_draw_route(entry[1])


func _draw_route(route: NavRoute) -> void:
	var previous := route.start_position
	var number := 0
	for step in route.steps:
		var color := Color.BLUE
		if step.is_flight():
			if not previous.is_equal_approx(step.launch_position):
				draw_line(to_local(previous), to_local(step.launch_position), Color.BLUE, 2.0)
			color = Color.RED if step.type == NavStep.Type.JUMP else Color.ORANGE
			var points := PackedVector2Array()
			for point in step.arc(route.profile):
				points.append(to_local(point))
			if points.size() >= 2:
				draw_polyline(points, color, 2.0)
		else:
			draw_line(to_local(previous), to_local(step.target), color, 2.0)
		number += 1
		draw_circle(to_local(step.target), 3.0, color)
		draw_string(ThemeDB.fallback_font, to_local(step.target) + Vector2(4, -4), str(number),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
		previous = step.target

#endregion


func _finish_graph(key: String, graph: PlatformGraph) -> void:
	_graphs[key] = graph
	print_verbose("Pathfinder: graph %s ready, %d nodes, %d edges, %.1f ms" % [
			key, graph.node_count, graph.edge_count(), graph.build_usec / 1000.0])
	graph_ready.emit(key)


func _cell_at(position: Vector2) -> Vector2i:
	return tile_map.local_to_map(tile_map.to_local(position))


## The node a body at position stands on: its own cell, else a neighbour whose
## floor its shape still rests on (centre hanging over a ledge), else the first
## node straight below (it is in the air and will fall there).
func _start_node(graph: PlatformGraph, profile: MovementProfile, position: Vector2) -> int:
	var cell := standing_cell(profile, position)
	var node := graph.node_at(cell)
	if node >= 0:
		return node
	var size := Vector2(tile_map.tile_set.tile_size)
	var inside := tile_map.to_local(position).x - (tile_map.map_to_local(cell).x - size.x * 0.5)
	var half_width := profile.body_size.x * 0.5
	if inside < half_width and graph.node_at(cell + Vector2i.LEFT) >= 0:
		return graph.node_at(cell + Vector2i.LEFT)
	if size.x - inside < half_width and graph.node_at(cell + Vector2i.RIGHT) >= 0:
		return graph.node_at(cell + Vector2i.RIGHT)
	var below := cell
	while _snapshot.contains(below) and not _snapshot.is_blocked(below):
		below.y += 1
		node = graph.node_at(below)
		if node >= 0:
			return node
	return -1


func _fill_steps(route: NavRoute, graph: PlatformGraph, edges: PackedInt32Array) -> void:
	var profile := route.profile
	var walk: NavStep = null
	for edge in edges:
		var from_cell := graph.node_cell[graph.edge_from[edge]]
		var to_cell := graph.node_cell[graph.edge_to[edge]]
		var move := graph.edge_move[edge]
		if move == PlatformGraph.Move.WALK:
			if walk == null:
				walk = NavStep.new()
				walk.type = NavStep.Type.WALK
				walk.from_cell = from_cell
				walk.cells.append(from_cell)
				route.steps.append(walk)
			walk.cells.append(to_cell)
			walk.to_cell = to_cell
			walk.target = standing_position(profile, to_cell)
			walk.duration += graph.edge_cost[edge]
			continue
		walk = null
		var step := NavStep.new()
		step.type = NavStep.Type.JUMP if move == PlatformGraph.Move.JUMP else NavStep.Type.DROP
		step.from_cell = from_cell
		step.to_cell = to_cell
		step.launch_position = standing_position(profile, from_cell)
		step.launch_velocity = graph.edge_velocity[edge]
		step.ledge_distance = graph.snapshot.cell_size.x * 0.5
		step.ticks = graph.edge_ticks[edge]
		step.duration = step.ticks * profile.delta_time()
		step.target = standing_position(profile, to_cell, graph.edge_landing_x[edge])
		route.steps.append(step)
