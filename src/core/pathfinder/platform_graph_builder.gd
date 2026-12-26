class_name PlatformGraphBuilder
extends RefCounted

var flights: FlightTemplates
var footprint: Array[Vector2i] = []
# tile indices of the nodes, sorted
var standing := PackedInt32Array()
var segment := PackedInt32Array()

var _graph: PlatformGraph
var _profile: MovementProfile
var _snapshot: TileSnapshot
var _origin: Vector2i
var _kinds: PackedByteArray
var _width: int
var _height: int
var _node_cell: Array[Vector2i] = []
var _node_index := PackedInt32Array()
var _node_support := PackedByteArray()
var _next_segment := 0
var _walk_cost: float
var _ramp_cost: float
# x y offset, z target node, w allowed move bits
var _landings: Array[Vector4i] = []


func _init(graph: PlatformGraph) -> void:
	_graph = graph
	_profile = graph.profile
	_snapshot = graph.snapshot
	_origin = _snapshot.origin
	_kinds = _snapshot.kinds
	_width = _snapshot.width
	_height = _snapshot.height
	_walk_cost = _snapshot.cell_size.x / _profile.run_speed
	_ramp_cost = _snapshot.cell_size.length() / _profile.run_speed


func build() -> void:
	flights = FlightTemplates.new(_profile, _snapshot)
	_landings.resize(flights.reach.size() * (flights.farthest * 2 + 1))
	_find_nodes()
	var node_count := _graph.node_count
	segment.resize(node_count)
	for row in _height:
		segment_row(row)
	var edges := GraphEdgeWriter.new(node_count)
	for node in node_count:
		edges.start_node(node)
		node_edges(node, edges)
	edges.publish(_graph)


func support_at(x: int, y: int) -> int:
	if x < 1 or y < 1 or x >= _width - 1 or y >= _height - 1:
		return -1
	var index := y * _width + x
	var below := _kinds[index + _width]
	if _kinds[index] != TileSnapshot.Kind.EMPTY or below == TileSnapshot.Kind.EMPTY:
		return -1
	for offset in footprint:
		var fx := x + offset.x
		var fy := y + offset.y
		if fx < 0 or fy < 0 or fx >= _width or _kinds[fy * _width + fx] != TileSnapshot.Kind.EMPTY:
			return -1
	return below


func segment_row(row: int) -> void:
	for k in range(standing.bsearch(row * _width), standing.bsearch((row + 1) * _width)):
		var node := _node_index[standing[k]]
		var left := _node_index[standing[k] - 1]
		if left >= 0 and _can_walk_between(left, node):
			segment[node] = segment[left]
		else:
			segment[node] = _next_segment
			_next_segment += 1


func node_edges(node: int, edges: GraphEdgeWriter) -> void:
	var grid := _node_cell[node] - _origin
	var index := grid.y * _width + grid.x
	for direction in range(-1, 2, 2):
		var side := _node_index[index + direction]
		if side >= 0 and segment[side] == segment[node]:
			edges.add(node, side, NavStep.Type.WALK, _walk_cost, Vector2.ZERO, 0, 0.0)
		# no ramp without a slope under the node or beside it
		if _kinds[index + direction] == TileSnapshot.Kind.EMPTY and _kinds[index + _width] == TileSnapshot.Kind.SOLID:
			continue
		var ramp := _ramp_neighbour(node, index, direction)
		if ramp >= 0:
			edges.add(node, ramp, NavStep.Type.WALK, _ramp_cost, Vector2.ZERO, 0, 0.0)
	if not _graph.is_walk_only(node):
		_add_flights(node, grid, index, edges)


func _find_nodes() -> void:
	var size := _snapshot.cell_size
	var half_width := _profile.body_size.x * 0.5
	var first_column := floori((size.x * 0.5 - half_width + FlightTemplates.CONTACT_EPSILON) / size.x)
	var last_column := floori((size.x * 0.5 + half_width - FlightTemplates.CONTACT_EPSILON) / size.x)
	var first_row := floori((size.y - _profile.body_size.y + FlightTemplates.CONTACT_EPSILON) / size.y)
	for row in range(first_row, 1):
		for column in range(first_column, last_column + 1):
			footprint.append(Vector2i(column, row))

	_node_index.resize(_kinds.size())
	_node_index.fill(-1)
	for y in range(1, _height - 1):
		var row := y * _width
		for index in range(row + 1, row + _width - 1):
			if _kinds[index + _width] == TileSnapshot.Kind.EMPTY or _kinds[index] != TileSnapshot.Kind.EMPTY:
				continue
			var support := support_at(index - row, y)
			if support >= 0:
				_node_index[index] = _node_cell.size()
				standing.append(index)
				_node_cell.append(Vector2i(index - row, y) + _origin)
				_node_support.append(support)
	_graph.node_index = _node_index
	_graph.node_cell = _node_cell
	_graph.node_support = _node_support
	_graph.node_count = _node_cell.size()


static func _surface_height(kind: int, side: int) -> float:
	match kind:
		TileSnapshot.Kind.SOLID:
			return 1.0
		TileSnapshot.Kind.SLOPE_UP_RIGHT:
			return 1.0 if side > 0 else 0.0
		TileSnapshot.Kind.SLOPE_UP_LEFT:
			return 1.0 if side < 0 else 0.0
	return -1.0


func _can_walk_between(left: int, right: int) -> bool:
	var a := _surface_height(_node_support[left], 1)
	var b := _surface_height(_node_support[right], -1)
	return a < 0.0 or b < 0.0 or is_equal_approx(a, b)


func _ramp_neighbour(node: int, index: int, direction: int) -> int:
	var slope := TileSnapshot.Kind.SLOPE_UP_RIGHT if direction > 0 else TileSnapshot.Kind.SLOPE_UP_LEFT
	if _kinds[index + direction] == slope and _surface_height(_node_support[node], direction) == 1.0:
		return _node_index[index + direction - _width]
	var down_slope := TileSnapshot.Kind.SLOPE_UP_LEFT if direction > 0 else TileSnapshot.Kind.SLOPE_UP_RIGHT
	if _kinds[index + _width] == down_slope:
		var lower := _node_index[index + direction + _width]
		if lower >= 0 and _surface_height(_node_support[lower], -direction) == 1.0:
			return lower
	return -1


func _add_flights(node: int, grid: Vector2i, index: int, edges: GraphEdgeWriter) -> void:
	var below := index + _width
	var up := 1 << NavStep.Type.JUMP if _kinds[index - _width] == TileSnapshot.Kind.EMPTY else 0
	var left := up
	var right := up
	if _kinds[index - 1] == TileSnapshot.Kind.EMPTY and _kinds[below - 1] == TileSnapshot.Kind.EMPTY:
		left |= 1 << NavStep.Type.DROP
	if _kinds[index + 1] == TileSnapshot.Kind.EMPTY and _kinds[below + 1] == TileSnapshot.Kind.EMPTY:
		right |= 1 << NavStep.Type.DROP
	if left | right == 0:
		return

	# every way down crosses the row of the floor underfoot
	var floor_left := below - _kinds.rfind(TileSnapshot.Kind.EMPTY, below)
	var floor_right := _kinds.find(TileSnapshot.Kind.EMPTY, below) - below
	var found := 0
	var rise := flights.max_rise
	var reach := flights.reach
	for dy in range(maxi(-rise, 1 - grid.y), mini(FlightTemplates.MAX_DROP_CELLS, _height - 2 - grid.y) + 1):
		var span := reach[dy + rise]
		if dy > 0 and span < floor_left and span < floor_right:
			continue
		var above := index + dy * _width
		var last := above + mini(span, _width - 1 - grid.x)
		for k in range(standing.bsearch(above - mini(span, grid.x)), standing.size()):
			var landing := standing[k]
			if landing > last:
				break
			var dx := landing - above
			if dx == 0 or (dy > 0 and dx < floor_right and dx > -floor_left):
				continue
			var target := _node_index[landing]
			if _node_support[target] != TileSnapshot.Kind.SOLID or _kinds[landing - _width] != TileSnapshot.Kind.EMPTY:
				continue
			if dy == 0 and segment[target] == segment[node]:
				continue
			var moves := up if dy <= 0 else (left if dx < 0 else right)
			if moves != 0:
				_landings[found] = Vector4i(dx, dy, target, moves)
				found += 1
	if found > 0:
		flights.add_clear(edges, node, grid, _landings, found)
