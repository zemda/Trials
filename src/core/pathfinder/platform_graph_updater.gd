class_name PlatformGraphUpdater
extends RefCounted

var _graph: PlatformGraph
var _builder: PlatformGraphBuilder
var _candidates: Array[Vector2i] = [Vector2i.ZERO, Vector2i.UP]
## cells around a changed cell whose nodes can have an edge the change breaks or opens
var _influence := Rect2i()


func _init(graph: PlatformGraph, builder: PlatformGraphBuilder) -> void:
	_graph = graph
	_builder = builder
	for offset in builder.footprint:
		if not _candidates.has(-offset):
			_candidates.append(-offset)
	var size := graph.snapshot.cell_size
	var body := graph.profile.body_size
	var across := ceili(body.x / size.x) + 2
	var tall := ceili(body.y / size.y) + 1
	var far := builder.flights.farthest_reach()
	var rise := builder.flights.max_rise
	_influence = Rect2i(-far - across, -rise - tall - 2, (far + across) * 2 + 1,
			rise + tall + FlightTemplates.MAX_DROP_CELLS + 5)


func update(changed: Array[Vector2i]) -> void:
	var old_count := _graph.node_count
	var origin := _graph.snapshot.origin
	var touched: Array[int] = []
	var rows: Dictionary[int, bool] = {}
	var seen: Dictionary[Vector2i, bool] = {}
	for cell in changed:
		for offset in _candidates:
			var grid := cell + offset - origin
			if not seen.has(grid):
				seen[grid] = true
				_refresh_node(grid, touched, rows)
	var node_count := _graph.node_count
	_builder.segment.resize(node_count)
	for row in rows:
		_builder.segment_row(row)
	var affected := PackedByteArray()
	affected.resize(node_count)
	for node in touched:
		affected[node] = 1
	for cell in changed:
		_mark_sources(cell, affected)
	_rebuild_edges(affected, old_count)


func cluster_size(sorted: Array[Vector2i]) -> int:
	var limit := sorted[0].x + (_influence.size.x >> 1)
	var count := 1
	while count < sorted.size() and sorted[count].x <= limit:
		count += 1
	return count


func _refresh_node(grid: Vector2i, touched: Array[int], rows: Dictionary[int, bool]) -> void:
	var snapshot := _graph.snapshot
	if grid.x < 1 or grid.y < 1 or grid.x >= snapshot.width - 1 or grid.y >= snapshot.height - 1:
		return
	var index := grid.y * snapshot.width + grid.x
	var support := _builder.support_at(grid.x, grid.y)
	var node_index := _graph.node_index
	var node_support := _graph.node_support
	var node := node_index[index]
	if node >= 0:
		if support < 0:
			node_index[index] = -node - 2
			var row := _builder.row_nodes[grid.y]
			row.remove_at(row.find(node))
		elif support != node_support[node]:
			node_support[node] = support
		else:
			return
	elif support >= 0:
		if node <= -2:
			node = -node - 2
			node_support[node] = support
		else:
			node = _graph.node_count
			_graph.node_cell.append(grid + snapshot.origin)
			node_support.append(support)
			_graph.node_count += 1
		node_index[index] = node
		var row := _builder.row_nodes[grid.y]
		row.insert(_builder.lower_bound(row, grid.x + snapshot.origin.x), node)
	else:
		return
	touched.append(node)
	rows[grid.y] = true


func _mark_sources(cell: Vector2i, affected: PackedByteArray) -> void:
	var snapshot := _graph.snapshot
	var node_cell := _graph.node_cell
	var low := cell.y - _influence.end.y + 1 - snapshot.origin.y
	var high := cell.y - _influence.position.y - snapshot.origin.y
	for row in range(maxi(low, 1), mini(high, snapshot.height - 2) + 1):
		var ids := _builder.row_nodes[row]
		for k in range(_builder.lower_bound(ids, cell.x - _influence.end.x + 1), ids.size()):
			var node := ids[k]
			if node_cell[node].x > cell.x - _influence.position.x:
				break
			affected[node] = 1


func _rebuild_edges(affected: PackedByteArray, old_count: int) -> void:
	var node_count := _graph.node_count
	var node_cell := _graph.node_cell
	var node_index := _graph.node_index
	var snapshot := _graph.snapshot
	var edges := GraphEdgeWriter.new(node_count)
	var run := 0
	for node in node_count:
		if node < old_count and affected[node] == 0:
			continue
		edges.copy_from(_graph, run, mini(node, old_count))
		edges.start_node(node)
		if node_index[snapshot.index(node_cell[node])] == node:
			_builder.node_edges(node, edges)
		run = node + 1
	edges.copy_from(_graph, run, old_count)
	edges.publish(_graph)
