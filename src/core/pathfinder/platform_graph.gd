class_name PlatformGraph
extends RefCounted
## build() can run on a worker thread as it only reads the snapshot and the profile, queries are main thread only.

var profile: MovementProfile
var snapshot: TileSnapshot
var build_usec := 0
var update_usec := 0
var version := 0

var node_count := 0
var node_cell: Array[Vector2i] = []
## -1 for no node, -node - 2 for a node that went away and keeps its number for when it comes back
var node_index := PackedInt32Array()
var node_support := PackedByteArray()

## edges of node n are edge_first[n] to edge_first[n + 1] - 1
var edge_first := PackedInt32Array()
var edge_from := PackedInt32Array()
var edge_to := PackedInt32Array()
var edge_move := PackedByteArray()
var edge_cost := PackedFloat32Array()
var edge_velocity := PackedVector2Array()
var edge_ticks := PackedInt32Array()
var edge_landing_x := PackedFloat32Array()

var _updater: PlatformGraphUpdater
var _reachable_cache: Dictionary[int, PackedByteArray] = {}


func _init(graph_profile: MovementProfile, tiles: TileSnapshot) -> void:
	profile = graph_profile
	snapshot = tiles


func build() -> void:
	var started := Time.get_ticks_usec()
	var builder := PlatformGraphBuilder.new(self)
	builder.build()
	_updater = PlatformGraphUpdater.new(self, builder)
	build_usec = Time.get_ticks_usec() - started


## Redoes only the nodes and edges that the snapshot cells changed since the build can affect.
func update(changed: Array[Vector2i]) -> void:
	var started := Time.get_ticks_usec()
	_reachable_cache.clear()
	_updater.update(changed)
	version += 1
	update_usec = Time.get_ticks_usec() - started


## How many of the sorted changed cells are near enough to the first one to be updated together.
func cluster_size(sorted: Array[Vector2i]) -> int:
	return _updater.cluster_size(sorted)


func edge_count() -> int:
	return edge_to.size()


func node_at(cell: Vector2i) -> int:
	if not snapshot.contains(cell):
		return -1
	return maxi(node_index[snapshot.index(cell)], -1)


func is_standable(cell: Vector2i) -> bool:
	return node_at(cell) >= 0


func is_walk_only(node: int) -> bool:
	return node_support[node] != TileSnapshot.Kind.SOLID


func has_edge(from_cell: Vector2i, to_cell: Vector2i, move: NavStep.Type, velocity := Vector2.ZERO) -> bool:
	var from := node_at(from_cell)
	var to := node_at(to_cell)
	if from < 0 or to < 0:
		return false
	for edge in range(edge_first[from], edge_first[from + 1]):
		if edge_to[edge] == to and edge_move[edge] == move and (move == NavStep.Type.WALK or edge_velocity[edge] == velocity):
			return true
	return false


func find_edges(start: int, goal: int) -> PackedInt32Array:
	var result := PackedInt32Array()
	if start < 0 or goal < 0 or start == goal:
		return result
	var goal_x := float(node_cell[goal].x)
	var heuristic_scale := snapshot.cell_size.x / profile.run_speed

	var best := PackedFloat32Array()
	best.resize(node_count)
	best.fill(INF)
	var via := PackedInt32Array()
	via.resize(node_count)
	via.fill(-1)
	var closed := PackedByteArray()
	closed.resize(node_count)

	var heap_score := PackedFloat32Array()
	var heap_node := PackedInt32Array()
	best[start] = 0.0
	_heap_push(heap_score, heap_node, absf(node_cell[start].x - goal_x) * heuristic_scale, start)

	while not heap_node.is_empty():
		var current := heap_node[0]
		_heap_pop(heap_score, heap_node)
		if closed[current] == 1:
			continue
		if current == goal:
			break
		closed[current] = 1
		var current_cost := best[current]
		for edge in range(edge_first[current], edge_first[current + 1]):
			var next := edge_to[edge]
			if closed[next] == 1:
				continue
			var cost := current_cost + edge_cost[edge]
			if cost < best[next]:
				best[next] = cost
				via[next] = edge
				_heap_push(heap_score, heap_node, cost + absf(node_cell[next].x - goal_x) * heuristic_scale, next)

	if via[goal] < 0:
		return result
	var node := goal
	while node != start:
		var edge := via[node]
		result.append(edge)
		node = edge_from[edge]
	result.reverse()
	return result


func reachable_from(start: int) -> PackedByteArray:
	if _reachable_cache.has(start):
		return _reachable_cache[start]
	var seen := PackedByteArray()
	seen.resize(node_count)
	if start >= 0:
		var stack := PackedInt32Array([start])
		seen[start] = 1
		while not stack.is_empty():
			var node := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			for edge in range(edge_first[node], edge_first[node + 1]):
				var next := edge_to[edge]
				if seen[next] == 0:
					seen[next] = 1
					stack.append(next)
	if _reachable_cache.size() >= 32:
		_reachable_cache.clear()
	_reachable_cache[start] = seen
	return seen


func closest_reachable(start: int, cell: Vector2i) -> int:
	var seen := reachable_from(start)
	var best_node := start
	var best_distance := INF
	var size := snapshot.cell_size
	for node in node_count:
		if seen[node] == 0:
			continue
		var distance := (Vector2(node_cell[node] - cell) * size).length_squared()
		if distance < best_distance:
			best_distance = distance
			best_node = node
	return best_node


func snap_goal(target: Vector2i, max_distance: int = 12) -> Vector2i:
	if is_standable(target):
		return target
	var best := Pathfinder.NO_CELL
	var best_score := INF
	for dy in range(int(-max_distance / 2.0), max_distance + 1):
		for dx in range(-max_distance, max_distance + 1):
			var cell := target + Vector2i(dx, dy)
			if not is_standable(cell):
				continue
			var vertical := float(dy) * 0.6 if dy >= 0 else float(-dy) * 1.5
			var score := float(dx * dx) + vertical * vertical
			if score < best_score:
				best_score = score
				best = cell
	return best


static func _heap_push(scores: PackedFloat32Array, nodes: PackedInt32Array, score: float, node: int) -> void:
	scores.append(score)
	nodes.append(node)
	var child := scores.size() - 1
	while child > 0:
		var parent := (child - 1) >> 1
		if scores[parent] <= score:
			break
		scores[child] = scores[parent]
		nodes[child] = nodes[parent]
		child = parent
	scores[child] = score
	nodes[child] = node


static func _heap_pop(scores: PackedFloat32Array, nodes: PackedInt32Array) -> void:
	var last := scores.size() - 1
	var score := scores[last]
	var node := nodes[last]
	scores.resize(last)
	nodes.resize(last)
	if last == 0:
		return
	var parent := 0
	while true:
		var child := parent * 2 + 1
		if child >= last:
			break
		if child + 1 < last and scores[child + 1] < scores[child]:
			child += 1
		if scores[child] >= score:
			break
		scores[parent] = scores[child]
		nodes[parent] = nodes[child]
		parent = child
	scores[parent] = score
	nodes[parent] = node
