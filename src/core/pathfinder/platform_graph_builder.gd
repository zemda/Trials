class_name PlatformGraphBuilder
extends RefCounted

var flights: FlightTemplates
## cells the body covers when it stands in cell (0, 0)
var footprint: Array[Vector2i] = []
## sorted by x
var row_nodes: Array[PackedInt32Array] = []
## nodes with the same segment walk to each other along their row
var segment := PackedInt32Array()

var _graph: PlatformGraph
var _profile: MovementProfile
var _snapshot: TileSnapshot
var _node_cell: Array[Vector2i] = []
var _node_support := PackedByteArray()
var _next_segment := 0


func _init(graph: PlatformGraph) -> void:
	_graph = graph
	_profile = graph.profile
	_snapshot = graph.snapshot


func build() -> void:
	flights = FlightTemplates.new(_profile, _snapshot)
	_find_nodes()
	var node_count := _graph.node_count
	segment.resize(node_count)
	for row in row_nodes.size():
		segment_row(row)
	var edges := GraphEdgeWriter.new(node_count)
	for node in node_count:
		edges.start_node(node)
		node_edges(node, edges)
	edges.publish(_graph)


## kind of the tile under the grid cell when a body can stand in it, -1 when it cannot
func support_at(x: int, y: int) -> int:
	if x < 1 or y < 1 or x >= _snapshot.width - 1 or y >= _snapshot.height - 1:
		return -1
	var index := y * _snapshot.width + x
	var below: int = _snapshot.kinds[index + _snapshot.width]
	if _snapshot.kinds[index] != TileSnapshot.Kind.EMPTY or below == TileSnapshot.Kind.EMPTY or not _fits(x, y):
		return -1
	return below


func segment_row(row: int) -> void:
	for node in row_nodes[row]:
		var left := _graph.node_at(_node_cell[node] + Vector2i.LEFT)
		if left >= 0 and _can_walk_between(left, node):
			segment[node] = segment[left]
		else:
			segment[node] = _next_segment
			_next_segment += 1


func node_edges(node: int, edges: GraphEdgeWriter) -> void:
	var cell := _node_cell[node]
	for direction: int in [-1, 1]:
		var side := _graph.node_at(cell + Vector2i(direction, 0))
		if side >= 0 and (_can_walk_between(side, node) if direction < 0 else _can_walk_between(node, side)):
			edges.add(node, side, NavStep.Type.WALK, _snapshot.cell_size.x / _profile.run_speed, Vector2.ZERO, 0, 0.0)
		var ramp := _ramp_neighbour(node, direction)
		if ramp >= 0:
			edges.add(node, ramp, NavStep.Type.WALK, _snapshot.cell_size.length() / _profile.run_speed, Vector2.ZERO, 0, 0.0)
	if not _graph.is_walk_only(node):
		_add_flights(node, edges)


func lower_bound(ids: PackedInt32Array, x: int) -> int:
	var low := 0
	var high := ids.size()
	while low < high:
		var middle := (low + high) >> 1
		if _node_cell[ids[middle]].x < x:
			low = middle + 1
		else:
			high = middle
	return low


func _find_nodes() -> void:
	var kinds := _snapshot.kinds
	var width := _snapshot.width
	var size := _snapshot.cell_size
	var half_width := _profile.body_size.x * 0.5
	var first_column := floori((size.x * 0.5 - half_width + FlightTemplates.CONTACT_EPSILON) / size.x)
	var last_column := floori((size.x * 0.5 + half_width - FlightTemplates.CONTACT_EPSILON) / size.x)
	var first_row := floori((size.y - _profile.body_size.y + FlightTemplates.CONTACT_EPSILON) / size.y)
	footprint.clear()
	for row in range(first_row, 1):
		for column in range(first_column, last_column + 1):
			footprint.append(Vector2i(column, row))

	var node_index := PackedInt32Array()
	node_index.resize(kinds.size())
	node_index.fill(-1)
	row_nodes.resize(_snapshot.height)
	for y in range(1, _snapshot.height - 1):
		var row := PackedInt32Array()
		for x in range(1, width - 1):
			var index := y * width + x
			var below: int = kinds[index + width]
			if kinds[index] != TileSnapshot.Kind.EMPTY or below == TileSnapshot.Kind.EMPTY or not _fits(x, y):
				continue
			node_index[index] = _node_cell.size()
			row.append(_node_cell.size())
			_node_cell.append(Vector2i(x, y) + _snapshot.origin)
			_node_support.append(below)
		row_nodes[y] = row
	_graph.node_index = node_index
	_graph.node_cell = _node_cell
	_graph.node_support = _node_support
	_graph.node_count = _node_cell.size()


func _fits(x: int, y: int) -> bool:
	var kinds := _snapshot.kinds
	var width := _snapshot.width
	for offset in footprint:
		var fx := x + offset.x
		var fy := y + offset.y
		if fx < 0 or fy < 0 or fx >= width or kinds[fy * width + fx] != TileSnapshot.Kind.EMPTY:
			return false
	return true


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


func _ramp_neighbour(node: int, direction: int) -> int:
	var cell := _node_cell[node]
	var slope := TileSnapshot.Kind.SLOPE_UP_RIGHT if direction > 0 else TileSnapshot.Kind.SLOPE_UP_LEFT
	if _snapshot.kind_at(cell + Vector2i(direction, 0)) == slope \
			and _surface_height(_node_support[node], direction) == 1.0:
		return _graph.node_at(cell + Vector2i(direction, -1))
	var down_slope := TileSnapshot.Kind.SLOPE_UP_LEFT if direction > 0 else TileSnapshot.Kind.SLOPE_UP_RIGHT
	if _snapshot.kind_at(cell + Vector2i(0, 1)) == down_slope:
		var lower := _graph.node_at(cell + Vector2i(direction, 1))
		if lower >= 0 and _surface_height(_node_support[lower], -direction) == 1.0:
			return lower
	return -1


func _add_flights(node: int, edges: GraphEdgeWriter) -> void:
	var cell := _node_cell[node]
	var grid := cell - _snapshot.origin
	var kinds := _snapshot.kinds
	var width := _snapshot.width
	var base := grid.y * width + grid.x
	var can_jump := kinds[base - width] == TileSnapshot.Kind.EMPTY
	var ledge_left := kinds[base - 1] == TileSnapshot.Kind.EMPTY and kinds[base - 1 + width] == TileSnapshot.Kind.EMPTY
	var ledge_right := kinds[base + 1] == TileSnapshot.Kind.EMPTY and kinds[base + 1 + width] == TileSnapshot.Kind.EMPTY
	if not can_jump and not ledge_left and not ledge_right:
		return

	var reach := flights.reach
	var max_rise := flights.max_rise
	for dy in range(-max_rise, FlightTemplates.MAX_DROP_CELLS + 1):
		var row := grid.y + dy
		if row < 1 or row >= _snapshot.height - 1 or row_nodes[row].is_empty():
			continue
		var span := reach[dy + max_rise]
		if span <= 0:
			continue
		var ids := row_nodes[row]
		for k in range(lower_bound(ids, cell.x - span), ids.size()):
			var target := ids[k]
			var dx := _node_cell[target].x - cell.x
			if dx > span:
				break
			if dx == 0 or _graph.is_walk_only(target):
				continue
			if kinds[base + dy * width + dx - width] != TileSnapshot.Kind.EMPTY:
				continue
			if dy == 0 and segment[target] == segment[node]:
				continue
			var can_drop := ledge_left if dx < 0 else ledge_right
			if not can_jump and not (dy > 0 and can_drop):
				continue
			for template: FlightTemplates.Template in flights.templates_for(dx, dy):
				if (can_drop if template.move == NavStep.Type.DROP else can_jump) and flights.is_clear(grid, template):
					edges.add(node, target, template.move, template.cost, template.velocity, template.ticks,
							template.landing_x)
					break
