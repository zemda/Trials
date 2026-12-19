class_name Pathfinder
extends Node2D

signal graph_ready(graph_key: String)

const NO_CELL := Vector2i(-2147483648, -2147483648)
const SETTLE_TICKS := 8
const HOLD_LIMIT_TICKS := 20
const CELL_INSET := 0.5

var tile_map: TileMapLayer
var debug_draw := true
var build_in_background := true

var update_usec := 0
var update_count := 0

var _tiles: TileSnapshot
var _snapshot: TileSnapshot
var _blocked := {}
var _pending := {}
var _first_change := 0
var _last_change := 0
var _stale := {}
var _graphs := {}
var _building := {}
var _debug_routes := {}


func _init(map: TileMapLayer = null) -> void:
	tile_map = map


func _ready() -> void:
	set_process(not _building.is_empty())
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if not _pending.is_empty() and _building.is_empty():
		var now := Engine.get_physics_frames()
		if now - _last_change >= SETTLE_TICKS or now - _first_change >= HOLD_LIMIT_TICKS:
			_apply_pending()
	if _stale.is_empty():
		if _pending.is_empty():
			set_physics_process(false)
		return
	var key: String = _stale.keys()[0]
	var cells: Array[Vector2i] = []
	cells.assign(_stale[key].keys())
	cells.sort()
	_stale.erase(key)
	var graph: PlatformGraph = _graphs[key]
	var count := graph.cluster_size(cells)
	if count < cells.size():
		var rest := {}
		for cell in cells.slice(count):
			rest[cell] = true
		_stale[key] = rest
		cells.resize(count)
	graph.update(cells)
	update_usec = graph.update_usec
	update_count += 1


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
		_tiles = TileSnapshot.from_tile_map(tile_map)
		_snapshot = _tiles.duplicate_snapshot()
		_blocked = _blocker_cells()
		for cell in _blocked:
			_snapshot.kinds[_snapshot.index(cell)] = TileSnapshot.Kind.SOLID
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

	route.graph_version = graph.version
	route.checked_version = graph.version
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


## False once the graph changed under the route so that a step from from_step on is gone, or a partial route might now get further.
func route_holds(route: NavRoute, from_step := 0) -> bool:
	var graph := graph_for(route.profile)
	if graph == null or route.checked_version == graph.version:
		return true
	if route.is_partial():
		return false
	for index in range(from_step, route.steps.size()):
		var step := route.steps[index]
		if step.type == NavStep.Type.WALK:
			for k in range(1, step.cells.size()):
				if not graph.has_edge(step.cells[k - 1], step.cells[k], PlatformGraph.Move.WALK):
					return false
		else:
			var move := PlatformGraph.Move.JUMP if step.type == NavStep.Type.JUMP else PlatformGraph.Move.DROP
			if not graph.has_edge(step.from_cell, step.to_cell, move, step.launch_velocity):
				return false
	if not graph.is_standable(route.end_cell):
		return false
	route.checked_version = graph.version
	return true


func graph_changed_since(route: NavRoute) -> bool:
	var graph := graph_for(route.profile)
	return graph != null and graph.version != route.graph_version


func graph_version(profile: MovementProfile) -> int:
	var graph := graph_for(profile)
	return graph.version if graph != null else -1


func goal_cell_for(profile: MovementProfile, to: Vector2) -> Vector2i:
	var graph := graph_for(profile)
	if graph == null:
		return NO_CELL
	var cell := graph.snap_goal(_cell_at(to))
	return cell if graph.is_standable(cell) else NO_CELL


func standing_cell(profile: MovementProfile, world_position: Vector2) -> Vector2i:
	var local := tile_map.to_local(world_position)
	var cell := tile_map.local_to_map(Vector2(local.x, local.y + profile.origin_to_bottom() - 1.0))
	if _snapshot != null and _snapshot.is_blocked(cell):
		cell.y -= 1
	return cell


func standing_position(profile: MovementProfile, cell: Vector2i, landing_x := 0.0) -> Vector2:
	var center := tile_map.map_to_local(cell)
	var floor_y := center.y + tile_map.tile_set.tile_size.y * 0.5
	return tile_map.to_global(Vector2(center.x + landing_x, floor_y - profile.origin_to_bottom()))


func cell_center(cell: Vector2i) -> Vector2:
	return tile_map.to_global(tile_map.map_to_local(cell))


func find_path(start: Vector2, end: Vector2, _character_width: int = 1, _character_height: int = 2) -> Array:
	var profile := MovementProfile.new()
	var route := find_route(profile, start, end)
	var path := []
	for step in route.steps:
		path.append({"position": step.target, "grid_pos": step.to_cell,
				"type": "move" if step.type == NavStep.Type.WALK else "jump"})
	return path


func show_route(requester: Object, route: NavRoute) -> void:
	if not DebugTools.enabled():
		return
	_debug_routes[requester.get_instance_id()] = [weakref(requester), route]
	queue_redraw()


func hide_route(requester: Object) -> void:
	if _debug_routes.erase(requester.get_instance_id()):
		queue_redraw()


func _draw() -> void:
	if not debug_draw or not DebugTools.enabled():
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


func _finish_graph(key: String, graph: PlatformGraph) -> void:
	_graphs[key] = graph
	print_verbose("Pathfinder: graph %s ready, %d nodes, %d edges, %.1f ms" % [
			key, graph.node_count, graph.edge_count(), graph.build_usec / 1000.0])
	graph_ready.emit(key)


func _cell_at(world_position: Vector2) -> Vector2i:
	return tile_map.local_to_map(tile_map.to_local(world_position))


func _start_node(graph: PlatformGraph, profile: MovementProfile, world_position: Vector2) -> int:
	var cell := standing_cell(profile, world_position)
	var node := graph.node_at(cell)
	if node >= 0:
		return node
	var size := Vector2(tile_map.tile_set.tile_size)
	var inside := tile_map.to_local(world_position).x - (tile_map.map_to_local(cell).x - size.x * 0.5)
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


func is_settled() -> bool:
	return _pending.is_empty() and _stale.is_empty()



## Asks every pathfinder to re-read the nav_blockers group once at the end of this tick, however many nodes ask.
static func refresh_world(asker: Node) -> void:
	if asker.is_inside_tree():
		asker.get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE,
				"pathfinder_managers", "refresh_blockers")


## The map cells a rectangle in global coordinates overlaps.
static func cells_in_rect(map: TileMapLayer, rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var inner := rect.grow(-CELL_INSET)
	var first := map.local_to_map(map.to_local(inner.position))
	var last := map.local_to_map(map.to_local(inner.end))
	for y in range(mini(first.y, last.y), maxi(first.y, last.y) + 1):
		for x in range(mini(first.x, last.x), maxi(first.x, last.x) + 1):
			out.append(Vector2i(x, y))
	return out


## Re-reads nav_cells(tile_map) of every node in the nav_blockers group: solid cells that bodies cannot pass and can stand on. Changes wait until the world has been still for SETTLE_TICKS, then each graph is updated once per cluster of nearby cells, one update per tick.
func refresh_blockers() -> void:
	if _snapshot == null:
		return
	var wanted := _blocker_cells()
	var was_empty := _pending.is_empty()
	for cell in _blocked:
		if not wanted.has(cell):
			_pending[cell] = true
	for cell in wanted:
		if not _blocked.has(cell):
			_pending[cell] = true
	_blocked = wanted
	if _pending.is_empty():
		return
	var now := Engine.get_physics_frames()
	if was_empty:
		_first_change = now
	_last_change = now
	set_physics_process(true)


func _apply_pending() -> void:
	var keys := _graphs.keys()
	keys.sort()
	for cell: Vector2i in _pending:
		var kind := TileSnapshot.Kind.SOLID if _blocked.has(cell) else _tiles.kind_at(cell)
		var index := _snapshot.index(cell)
		if _snapshot.kinds[index] == kind:
			continue
		_snapshot.kinds[index] = kind
		for key in keys:
			if not _stale.has(key):
				_stale[key] = {}
			_stale[key][cell] = true
	_pending.clear()


func _blocker_cells() -> Dictionary:
	var cells := {}
	if not is_inside_tree():
		return cells
	var world := tile_map.get_world_2d()
	for node in get_tree().get_nodes_in_group("nav_blockers"):
		if node.is_queued_for_deletion() or node.get_world_2d() != world:
			continue
		for cell in node.nav_cells(tile_map):
			if _snapshot.contains(cell):
				cells[cell] = true
	return cells
