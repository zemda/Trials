class_name PlatformGraph
extends RefCounted
## Navigation graph of one tile map for one movement profile, and A* over it.
##
## Nodes are the cells a body can stand in: an empty cell with collision below
## and room for the body. Edges are moves between them, each with its travel time
## in seconds as cost:
##   WALK  horizontally adjacent cells on one floor, or one cell along a 45 degree ramp.
##   JUMP  a launch from the centre of a cell with an upward speed (one of a few
##         fractions of the profile's jump speed) and a constant horizontal speed.
##   DROP  walking off a ledge at a constant horizontal speed.
## Flights come from JumpTrajectory, the same model the follower executes. A flight
## is accepted only if the body's swept shape touches no blocked cell before it
## lands on the target cell. The cells a flight sweeps depend only on its shape
## relative to the launch cell, so they are computed once per (dx, dy, speed)
## "template" and every launch cell just checks those cells in the grid. Between
## two cells the cheapest clear template becomes the edge (shortest flight time;
## a low jump usually wins, a high one is used when something is in the way).
##
## Thread safety: build() only reads the snapshot and the profile, so it may run on
## a worker thread. Queries (find_edges, reachable_from, ...) are main thread only.

enum Move { WALK, JUMP, DROP }

## Upward launch speeds tried, as fractions of the profile's jump speed, lowest first.
const JUMP_FRACTIONS: Array[float] = [0.5, 0.65, 0.8, 0.9, 1.0]
## Extra cost of leaving the floor, in seconds, so walking wins ties.
const JUMP_PENALTY := 0.12
const DROP_PENALTY := 0.06
## Clearance the body keeps from blocked cells while in the air, in pixels.
const FLIGHT_MARGIN := 0.25
## A second landing spot this many pixels nearer to the launch than the target's
## centre, used when the centre is out of reach.
const NEAR_LANDING := 5.0
## Longest planned drop, in cells. Longer falls are not used for routes.
const MAX_DROP_CELLS := 20
## Penetration below which a resting contact is not a collision, in pixels.
const CONTACT_EPSILON := 0.02

var profile: MovementProfile
var snapshot: TileSnapshot
var build_usec := 0
var template_count := 0
var swept_count := 0

var node_count := 0
var node_cell: Array[Vector2i] = []
var node_index := PackedInt32Array() # per snapshot cell: node id or -1
var node_support := PackedByteArray() # TileSnapshot.Kind below each node

var edge_first := PackedInt32Array() # CSR: edges of node n are edge_first[n] .. edge_first[n + 1] - 1
var edge_from := PackedInt32Array()
var edge_to := PackedInt32Array()
var edge_move := PackedByteArray()
var edge_cost := PackedFloat32Array()
var edge_velocity := PackedVector2Array()
var edge_ticks := PackedInt32Array()
var edge_landing_x := PackedFloat32Array() # landing point relative to the target cell centre, px

var _row_first := PackedInt32Array() # per grid row: first node id (nodes are sorted by row, then x)
var _row_count := PackedInt32Array()
var _segment := PackedInt32Array() # id of the walkable run of cells a node belongs to
var _footprint: Array[Vector2i] = [] # cells a standing body occupies, relative to its cell
var _templates := {} # (dx, dy) key -> Array of _Template
var _vertical_ticks := {} # Vector2(speed, dy) -> landing tick of a jump
var _reach := PackedInt32Array() # per drop (dy + rise offset): widest dx in cells
var _max_rise := 0
var _reachable_cache := {}


class _Template:
	var dx: int
	var dy: int
	var move: int
	var velocity: Vector2
	var ticks: int
	var cost: float
	var landing_x: float
	var flight: JumpTrajectory # dropped once swept
	var swept := false
	var relative: Array[Vector2i] = [] # cells the body passes, relative to the launch cell, in order
	var cells := PackedInt32Array() # the same as grid index offsets
	var min_cell := Vector2i.ZERO
	var max_cell := Vector2i.ZERO


func _init(graph_profile: MovementProfile, tiles: TileSnapshot) -> void:
	profile = graph_profile
	snapshot = tiles


func build() -> void:
	var started := Time.get_ticks_usec()
	_compute_reach()
	_find_nodes()
	_build_edges()
	build_usec = Time.get_ticks_usec() - started


func edge_count() -> int:
	return edge_to.size()


func node_at(cell: Vector2i) -> int:
	if not snapshot.contains(cell):
		return -1
	return node_index[snapshot.index(cell)]


func is_standable(cell: Vector2i) -> bool:
	return node_at(cell) >= 0


## True when nobody should launch from or land on this node (slopes, odd shapes):
## the body does not stand at the height the flight model assumes there.
func is_walk_only(node: int) -> bool:
	return node_support[node] != TileSnapshot.Kind.SOLID


#region Queries

## A* over the graph. Returns the edge ids from start to goal, or an empty
## array when the goal is unreachable (or equal to start).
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


## Marks every node reachable from start (1) in an array indexed by node id.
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


## The node reachable from start that is closest to cell (straight-line distance).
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


## The standable cell that best stands in for target: the target itself if a body
## can stand there, else a nearby one, preferring cells below the target (a
## player in the air is usually above the floor they will land on).
func snap_goal(target: Vector2i, max_distance: int = 12) -> Vector2i:
	if is_standable(target):
		return target
	var best := Vector2i(-1, -1)
	var best_score := INF
	for dy in range(-max_distance / 2, max_distance + 1):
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

#endregion


#region Building

## How high a full jump lands and how far a flight can go for each drop height.
func _compute_reach() -> void:
	var size := snapshot.cell_size
	_max_rise = 0
	while _max_rise < 32:
		var flight := JumpTrajectory.simulate(profile, Vector2(0.0, -profile.jump_speed), 0.0,
				JumpTrajectory.MAX_TICKS, -(_max_rise + 1) * size.y)
		if flight.landing_tick <= 0:
			break
		_max_rise += 1
	_reach.resize(_max_rise + MAX_DROP_CELLS + 1)
	for i in _reach.size():
		var dy := i - _max_rise
		var flight := JumpTrajectory.simulate(profile, Vector2(0.0, -profile.jump_speed), 0.0,
				JumpTrajectory.MAX_TICKS, dy * size.y)
		var ticks := maxi(flight.landing_tick, 0)
		var distance := profile.run_speed * ticks * profile.delta_time() + NEAR_LANDING
		_reach[i] = ceili(distance / size.x)


func _find_nodes() -> void:
	var kinds := snapshot.kinds
	var width := snapshot.width
	var size := snapshot.cell_size
	_footprint.clear()
	# Cells covered by a body standing on the floor in the middle of cell (0, 0).
	var half_width := profile.body_size.x * 0.5
	var first_column := floori((size.x * 0.5 - half_width + CONTACT_EPSILON) / size.x)
	var last_column := floori((size.x * 0.5 + half_width - CONTACT_EPSILON) / size.x)
	var first_row := floori((size.y - profile.body_size.y + CONTACT_EPSILON) / size.y)
	for row in range(first_row, 1):
		for column in range(first_column, last_column + 1):
			_footprint.append(Vector2i(column, row))

	node_index.resize(kinds.size())
	node_index.fill(-1)
	_row_first.resize(snapshot.height)
	_row_count.resize(snapshot.height)
	node_cell.clear()
	node_support.clear()

	for y in range(1, snapshot.height - 1):
		_row_first[y] = node_cell.size()
		for x in range(1, width - 1):
			var index := y * width + x
			var below: int = kinds[index + width]
			if kinds[index] != TileSnapshot.Kind.EMPTY or below == TileSnapshot.Kind.EMPTY:
				continue
			var fits := true
			for offset in _footprint:
				var fx := x + offset.x
				var fy := y + offset.y
				if fx < 0 or fy < 0 or fx >= width or kinds[fy * width + fx] != TileSnapshot.Kind.EMPTY:
					fits = false
					break
			if not fits:
				continue
			node_index[index] = node_cell.size()
			node_cell.append(Vector2i(x, y) + snapshot.origin)
			node_support.append(below)
		_row_count[y] = node_cell.size() - _row_first[y]
	node_count = node_cell.size()


func _build_edges() -> void:
	_segment.resize(node_count)
	var segment_id := -1
	for node in node_count:
		var cell := node_cell[node]
		var left := node_at(cell + Vector2i.LEFT)
		if left >= 0 and _can_walk_between(left, node):
			_segment[node] = _segment[left]
		else:
			segment_id += 1
			_segment[node] = segment_id

	edge_first.resize(node_count + 1)
	var walk_cost := snapshot.cell_size.x / profile.run_speed
	var ramp_cost := snapshot.cell_size.length() / profile.run_speed
	for node in node_count:
		edge_first[node] = edge_to.size()
		var cell := node_cell[node]
		for direction in [-1, 1]:
			var side := node_at(cell + Vector2i(direction, 0))
			if side >= 0 and _can_walk_between(mini(node, side), maxi(node, side)):
				_add_edge(node, side, Move.WALK, walk_cost, Vector2.ZERO, 0, 0.0)
			var ramp := _ramp_neighbour(node, direction)
			if ramp >= 0:
				_add_edge(node, ramp, Move.WALK, ramp_cost, Vector2.ZERO, 0, 0.0)
		if not is_walk_only(node):
			_add_flights(node)
	edge_first[node_count] = edge_to.size()


func _add_edge(from: int, to: int, move: int, cost: float, velocity: Vector2, ticks: int,
		landing_x: float) -> void:
	edge_from.append(from)
	edge_to.append(to)
	edge_move.append(move)
	edge_cost.append(cost)
	edge_velocity.append(velocity)
	edge_ticks.append(ticks)
	edge_landing_x.append(landing_x)


## Height of a support tile's top surface at its left (side -1) or right (+1)
## edge, as a fraction of the cell: 1 is the top, 0 the bottom, -1 unknown.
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
	var a := _surface_height(node_support[left], 1)
	var b := _surface_height(node_support[right], -1)
	return a < 0.0 or b < 0.0 or is_equal_approx(a, b)


## The node one cell up a 45 degree ramp that starts right next to node, or -1.
func _ramp_neighbour(node: int, direction: int) -> int:
	var cell := node_cell[node]
	var slope := TileSnapshot.Kind.SLOPE_UP_RIGHT if direction > 0 else TileSnapshot.Kind.SLOPE_UP_LEFT
	if snapshot.kind_at(cell + Vector2i(direction, 0)) == slope \
			and _surface_height(node_support[node], direction) == 1.0:
		return node_at(cell + Vector2i(direction, -1))
	# Walking down a ramp is the same edge seen from its upper end.
	var below := cell + Vector2i(0, 1)
	var down_slope := TileSnapshot.Kind.SLOPE_UP_LEFT if direction > 0 else TileSnapshot.Kind.SLOPE_UP_RIGHT
	if snapshot.kind_at(below) == down_slope:
		var lower := node_at(cell + Vector2i(direction, 1))
		if lower >= 0 and _surface_height(node_support[lower], -direction) == 1.0:
			return lower
	return -1


func _add_flights(node: int) -> void:
	var cell := node_cell[node]
	var grid := cell - snapshot.origin
	var base := grid.y * snapshot.width + grid.x
	var kinds := snapshot.kinds
	var width := snapshot.width
	var can_jump := kinds[base - width] == TileSnapshot.Kind.EMPTY
	var ledge := [false, false] # walking off to the left, to the right
	for side in 2:
		var direction := -1 if side == 0 else 1
		ledge[side] = kinds[base + direction] == TileSnapshot.Kind.EMPTY \
				and kinds[base + direction + width] == TileSnapshot.Kind.EMPTY
	if not can_jump and not ledge[0] and not ledge[1]:
		return

	for dy in range(-_max_rise, MAX_DROP_CELLS + 1):
		var row := grid.y + dy
		if row < 1 or row >= snapshot.height - 1 or _row_count[row] == 0:
			continue
		var reach := _reach[dy + _max_rise]
		if reach <= 0:
			continue
		var first := _lower_bound(row, cell.x - reach)
		var last := _row_first[row] + _row_count[row]
		for target in range(first, last):
			var target_cell := node_cell[target]
			var dx := target_cell.x - cell.x
			if dx > reach:
				break
			if dx == 0 or is_walk_only(target):
				continue
			# Flights come down onto the target from above.
			if kinds[base + dy * width + dx - width] != TileSnapshot.Kind.EMPTY:
				continue
			if dy == 0 and _segment[target] == _segment[node]:
				continue
			var side := 0 if dx < 0 else 1
			if not can_jump and not (dy > 0 and ledge[side]):
				continue
			for template: _Template in _templates_for(dx, dy):
				if template.move == Move.DROP:
					if not ledge[side]:
						continue
				elif not can_jump:
					continue
				if _is_clear(grid, template):
					_add_edge(node, target, template.move, template.cost, template.velocity, template.ticks,
							template.landing_x)
					break


func _lower_bound(row: int, x: int) -> int:
	var low := _row_first[row]
	var high := low + _row_count[row]
	while low < high:
		var middle := (low + high) >> 1
		if node_cell[middle].x < x:
			low = middle + 1
		else:
			high = middle
	return low


func _is_clear(grid: Vector2i, template: _Template) -> bool:
	if not template.swept:
		_sweep(template)
	if grid.x + template.min_cell.x < 0 or grid.y + template.min_cell.y < 0 \
			or grid.x + template.max_cell.x >= snapshot.width or grid.y + template.max_cell.y >= snapshot.height:
		return false
	var kinds := snapshot.kinds
	var base := grid.y * snapshot.width + grid.x
	for offset in template.cells:
		if kinds[base + offset] != TileSnapshot.Kind.EMPTY:
			return false
	return true


## Flights from a cell to the cell (dx, dy) away, cheapest first. Only the
## trajectory is solved here; the swept cells are computed on first use.
func _templates_for(dx: int, dy: int) -> Array:
	var key := _template_key(dx, dy)
	if _templates.has(key):
		return _templates[key]
	var size := snapshot.cell_size
	var direction := signf(dx)
	var speeds: Array[float] = []
	if dy > 0:
		speeds.append(0.0)
	for fraction in JUMP_FRACTIONS:
		speeds.append(fraction * profile.jump_speed)

	var list: Array = []
	var dt := profile.delta_time()
	for landing_x in [0.0, -direction * NEAR_LANDING]:
		var offset := Vector2(dx * size.x + landing_x, dy * size.y)
		for speed in speeds:
			var flight: JumpTrajectory = null
			var velocity: Vector2
			var ticks: int
			if speed == 0.0:
				flight = JumpTrajectory.solve(profile, offset, 0.0, size.x * 0.5)
				if flight == null:
					continue
				velocity = flight.launch_velocity
				ticks = flight.landing_tick
			else:
				# Same as JumpTrajectory.solve, with the vertical part cached per
				# (speed, drop); the flight itself is simulated when swept.
				ticks = _jump_landing_tick(speed, dy)
				if ticks <= 0:
					continue
				var horizontal := absf(offset.x) / (ticks * dt)
				if horizontal > profile.run_speed + 0.001:
					continue
				velocity = Vector2(direction * horizontal, -speed)
			var template := _Template.new()
			template.dx = dx
			template.dy = dy
			template.move = Move.DROP if speed == 0.0 else Move.JUMP
			template.velocity = velocity
			template.ticks = ticks
			template.cost = ticks * dt + (DROP_PENALTY if speed == 0.0 else JUMP_PENALTY)
			template.landing_x = landing_x
			template.flight = flight
			list.append(template)
		if not list.is_empty():
			break # the centre of the cell is reachable, no need to aim short
	list.sort_custom(func(a: _Template, b: _Template) -> bool: return a.cost < b.cost)
	_templates[key] = list
	template_count += list.size()
	return list


## Tick on which a jump with this upward speed lands dy cells lower (-1: never).
func _jump_landing_tick(speed: float, dy: int) -> int:
	var key := Vector2(speed, dy)
	if not _vertical_ticks.has(key):
		var flight := JumpTrajectory.simulate(profile, Vector2(0.0, -speed), 0.0, JumpTrajectory.MAX_TICKS,
				dy * snapshot.cell_size.y)
		_vertical_ticks[key] = flight.landing_tick
	return _vertical_ticks[key]


static func _template_key(dx: int, dy: int) -> int:
	return (dy + 512) * 1024 + dx + 512


## Records which cells the body's shape passes through during flight, relative
## to the launch cell. Resting contacts at the start and the end are allowed;
## in between the body keeps FLIGHT_MARGIN from everything.
func _sweep(template: _Template) -> void:
	template.swept = true
	swept_count += 1
	var mirror := _mirror_of(template)
	if mirror != null:
		for cell in mirror.relative:
			_add_swept_cell(template, Vector2i(-cell.x, cell.y))
		template.flight = null
		return
	var flight := template.flight
	template.flight = null
	var size := snapshot.cell_size
	if flight == null:
		flight = JumpTrajectory.simulate(profile, template.velocity, size.x * 0.5, template.ticks + 1,
				template.dy * size.y + 0.0)
		if flight.landing_tick != template.ticks:
			# Cannot happen with a consistent model; make the template unusable.
			_add_swept_cell(template, Vector2i(0, 1))
			return
	var start := Vector2(size.x * 0.5, size.y - profile.body_size.y * 0.5)
	var half := profile.body_size * 0.5
	var radius := profile.radius()
	var circle := profile.shape == MovementProfile.Shape.CIRCLE
	var on_floor_until := flight.leave_tick if flight.launch_velocity.y >= 0.0 else 1
	var last := flight.positions.size() - 1
	var seen := {}

	for tick in range(1, last + 1):
		var b := start + flight.positions[tick]
		var touching := tick <= on_floor_until or tick == last
		# On the floor a circle rolls around the ledge corner; the straight chord
		# between two ticks would cut into it, so only the tick positions are
		# checked there (a tick moves a few pixels, no cell can be skipped).
		var rolling := circle and tick <= on_floor_until
		var a := b if rolling else start + flight.positions[tick - 1]
		var reach := (radius if circle else 0.0) + (-CONTACT_EPSILON if touching else FLIGHT_MARGIN)
		var extent := Vector2(reach, reach) if circle else half + Vector2(reach, reach)
		var low := a.min(b) - extent
		var high := a.max(b) + extent
		for row in range(floori(low.y / size.y), floori(high.y / size.y) + 1):
			for column in range(floori(low.x / size.x), floori(high.x / size.x) + 1):
				var key := row * 4096 + column
				if seen.has(key):
					continue
				var cell_min := Vector2(column * size.x, row * size.y)
				var cell_max := cell_min + size
				var hit: bool
				if circle:
					hit = _segment_rect_distance(a, b, cell_min, cell_max) < reach
				else:
					hit = high.x - cell_min.x > 0.0 and cell_max.x - low.x > 0.0 \
							and high.y - cell_min.y > 0.0 and cell_max.y - low.y > 0.0
				if not hit:
					continue
				seen[key] = true
				_add_swept_cell(template, Vector2i(column, row))


## The already swept template for the same flight mirrored left to right, if any.
func _mirror_of(template: _Template) -> _Template:
	var key := _template_key(-template.dx, template.dy)
	if not _templates.has(key):
		return null
	for other: _Template in _templates[key]:
		if other.swept and other.flight == null and other.move == template.move \
				and is_equal_approx(other.velocity.y, template.velocity.y) \
				and is_equal_approx(other.landing_x, -template.landing_x) and not other.relative.is_empty():
			return other
	return null


func _add_swept_cell(template: _Template, cell: Vector2i) -> void:
	if template.relative.is_empty():
		template.min_cell = cell
		template.max_cell = cell
	template.relative.append(cell)
	template.cells.append(cell.y * snapshot.width + cell.x)
	template.min_cell = template.min_cell.min(cell)
	template.max_cell = template.max_cell.max(cell)


## Shortest distance between segment a-b and an axis aligned rectangle (0 if they meet).
static func _segment_rect_distance(a: Vector2, b: Vector2, rect_min: Vector2, rect_max: Vector2) -> float:
	var best := minf(_point_rect_distance(a, rect_min, rect_max), _point_rect_distance(b, rect_min, rect_max))
	if best == 0.0:
		return 0.0
	# Liang-Barsky clip: does the segment pass through the rectangle?
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	if absf(d.x) > 0.000001:
		var ta := (rect_min.x - a.x) / d.x
		var tb := (rect_max.x - a.x) / d.x
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	elif a.x < rect_min.x or a.x > rect_max.x:
		t1 = -1.0
	if absf(d.y) > 0.000001:
		var ta := (rect_min.y - a.y) / d.y
		var tb := (rect_max.y - a.y) / d.y
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	elif a.y < rect_min.y or a.y > rect_max.y:
		t1 = -1.0
	if t0 <= t1:
		return 0.0
	best = minf(best, _point_segment_distance(rect_min, a, b))
	best = minf(best, _point_segment_distance(rect_max, a, b))
	best = minf(best, _point_segment_distance(Vector2(rect_max.x, rect_min.y), a, b))
	return minf(best, _point_segment_distance(Vector2(rect_min.x, rect_max.y), a, b))


static func _point_rect_distance(point: Vector2, rect_min: Vector2, rect_max: Vector2) -> float:
	var dx := maxf(maxf(rect_min.x - point.x, 0.0), point.x - rect_max.x)
	var dy := maxf(maxf(rect_min.y - point.y, 0.0), point.y - rect_max.y)
	return sqrt(dx * dx + dy * dy)


static func _point_segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var d := b - a
	var length_squared := d.length_squared()
	if length_squared <= 0.0:
		return point.distance_to(a)
	var t := clampf((point - a).dot(d) / length_squared, 0.0, 1.0)
	return point.distance_to(a + d * t)

#endregion
