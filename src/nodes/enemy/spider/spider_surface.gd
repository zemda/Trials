extends RefCounted
## The outline of the tiles a spider walks (distance along it: u) and the smooth path its body follows above it (distance: s).

const Q := 4.0
const STEP := 1.0
const SMOOTH_RADIUS := 2.0
const FILLET_RADIUS := 12.0
const FILLET_REACH := 18.0
const SHARP_TURN := 0.35
const SMOOTH_PASSES := 3
const MAX_EDGES := 4096
const NO_EDGE := Vector4i.ZERO
const EMPTY := 0
const FULL := 1
const PARTIAL := 2

var closed := false
var points := PackedVector2Array()
var normals := PackedVector2Array()
var lengths := PackedFloat64Array()
var length := 0.0
var start_u := 0.0

var height := 8.0
var body_points := PackedVector2Array()
var body_angles := PackedFloat64Array()
var body_u := PackedFloat64Array()
var body_length := 0.0
var rest_offsets := PackedFloat64Array()

var _legs := 0
var _map: TileMapLayer
var _edge_cache := {}
var _shape_cache := {}
var _cell_kinds := {}
var _tile := Vector2.ONE
var _from_global := Transform2D.IDENTITY


static func find_tile_map(from: Node2D, preferred: TileMapLayer = null) -> TileMapLayer:
	if preferred != null and is_instance_valid(preferred):
		return preferred
	var ancestor := from.get_parent()
	while ancestor != null:
		var best := _closest_layer(ancestor.find_children("*", "TileMapLayer", true, false), from)
		if best != null:
			return best
		ancestor = ancestor.get_parent()
	for manager in from.get_tree().get_nodes_in_group("pathfinder_manager"):
		var layer = manager.get("tile_map")
		if layer is TileMapLayer:
			return layer
	return null


static func _closest_layer(layers: Array, from: Node2D) -> TileMapLayer:
	var best: TileMapLayer = null
	var best_distance := INF
	for node in layers:
		var layer := node as TileMapLayer
		if not layer.collision_enabled or layer.tile_set == null or layer.tile_set.get_physics_layers_count() == 0:
			continue
		if layer.get_world_2d() != from.get_world_2d():
			continue
		var cell := layer.local_to_map(layer.to_local(from.global_position))
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if layer.get_cell_source_id(cell + Vector2i(dx, dy)) != -1:
					var distance := Vector2(dx, dy).length()
					if distance < best_distance:
						best_distance = distance
						best = layer
	return best


## Traces `reach` px of outline to each side of the point nearest to `near`; false when no outline is within `snap_distance`.
func trace(map: TileMapLayer, near: Vector2, reach: float, snap_distance: float) -> bool:
	_map = map
	_from_global = map.global_transform.affine_inverse()
	_tile = Vector2(map.tile_set.tile_size)
	var local_near := map.to_local(near)
	var start := _nearest_edge(local_near, snap_distance)
	if start == NO_EDGE:
		return false
	var start_a := _to_px(Vector2i(start.x, start.y))
	var start_b := _to_px(Vector2i(start.z, start.w))
	var along := clampf((local_near - start_a).dot(start_b - start_a) / start_a.distance_squared_to(start_b), 0.0, 1.0)
	var start_length := _edge_length(start)

	var forward: Array[Vector4i] = []
	var travelled := start_length * (1.0 - along)
	var within := -1
	var edge := start
	var loop := false
	while travelled < reach * 2.0 and forward.size() < MAX_EDGES:
		edge = _next_edge(edge)
		if edge == NO_EDGE:
			break
		if edge == start:
			loop = true
			break
		if travelled >= reach and within < 0:
			within = forward.size()
		forward.append(edge)
		travelled += _edge_length(edge)
	if not loop and within >= 0:
		forward.resize(within)

	var backward: Array[Vector4i] = []
	if not loop:
		travelled = start_length * along
		edge = start
		while travelled < reach and backward.size() < MAX_EDGES:
			edge = _previous_edge(edge)
			if edge == NO_EDGE or edge == start:
				break
			backward.append(edge)
			travelled += _edge_length(edge)

	var chain: Array[Vector4i] = []
	for i in range(backward.size() - 1, -1, -1):
		chain.append(backward[i])
	var start_index := chain.size()
	chain.append(start)
	chain.append_array(forward)

	closed = loop
	var local_points: Array[Vector2] = [_to_px(Vector2i(chain[0].x, chain[0].y))]
	var start_vertex := 0
	for i in chain.size():
		var b := _to_px(Vector2i(chain[i].z, chain[i].w))
		if i == start_index:
			start_vertex = local_points.size() - 1
		elif local_points.size() >= 2:
			var before: Vector2 = local_points[-2]
			var a: Vector2 = local_points[-1]
			if absf((a - before).normalized().cross((b - a).normalized())) < 0.0001 and (a - before).dot(b - a) > 0.0:
				local_points[-1] = b
				continue
		local_points.append(b)
	if closed:
		local_points.pop_back()

	var flip := map.global_transform.determinant() < 0.0
	points.resize(local_points.size())
	for i in local_points.size():
		points[i] = map.to_global(local_points[i])
	var edges := points.size() if closed else points.size() - 1
	normals.resize(edges)
	lengths.resize(edges + 1)
	lengths[0] = 0.0
	for i in edges:
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var d := (b - a).normalized()
		normals[i] = Vector2(-d.y, d.x) if flip else Vector2(d.y, -d.x)
		lengths[i + 1] = lengths[i] + a.distance_to(b)
	length = lengths[edges]
	start_u = lengths[start_vertex] + start_length * along
	return true


func _nearest_edge(near: Vector2, snap_distance: float) -> Vector4i:
	var tile := Vector2(_map.tile_set.tile_size)
	var center := _map.local_to_map(near)
	var radius := ceili(snap_distance / minf(tile.x, tile.y)) + 1
	var best := NO_EDGE
	var best_distance := snap_distance
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cell := center + Vector2i(dx, dy)
			for edge in _edges_of(cell):
				if not _is_boundary(edge, cell):
					continue
				var a := _to_px(Vector2i(edge.x, edge.y))
				var b := _to_px(Vector2i(edge.z, edge.w))
				var d := (b - a).normalized()
				if (near - a).dot(Vector2(d.y, -d.x)) < -2.0:
					continue
				var distance := Geometry2D.get_closest_point_to_segment(near, a, b).distance_to(near)
				if distance < best_distance - 0.001:
					best_distance = distance
					best = edge
	return best


func _next_edge(edge: Vector4i) -> Vector4i:
	var vertex := Vector2i(edge.z, edge.w)
	var incoming := Vector2(edge.z - edge.x, edge.w - edge.y).normalized()
	var best := NO_EDGE
	var best_turn := -INF
	for cell in _cells_at(vertex):
		for candidate in _edges_of(cell):
			if candidate.x != vertex.x or candidate.y != vertex.y or not _is_boundary(candidate, cell):
				continue
			var outgoing := Vector2(candidate.z - candidate.x, candidate.w - candidate.y).normalized()
			var turn := atan2(incoming.cross(outgoing), incoming.dot(outgoing))
			if absf(absf(turn) - PI) > 0.0001 and turn > best_turn:
				best_turn = turn
				best = candidate
	return best


func _previous_edge(edge: Vector4i) -> Vector4i:
	var vertex := Vector2i(edge.x, edge.y)
	var outgoing := Vector2(edge.z - edge.x, edge.w - edge.y).normalized()
	var best := NO_EDGE
	var best_turn := -INF
	for cell in _cells_at(vertex):
		for candidate in _edges_of(cell):
			if candidate.z != vertex.x or candidate.w != vertex.y or not _is_boundary(candidate, cell):
				continue
			var incoming := Vector2(candidate.z - candidate.x, candidate.w - candidate.y).normalized()
			var turn := atan2(incoming.cross(outgoing), incoming.dot(outgoing))
			if absf(absf(turn) - PI) > 0.0001 and turn > best_turn:
				best_turn = turn
				best = candidate
	return best


func _cells_at(vertex: Vector2i) -> Array[Vector2i]:
	var at := _to_px(vertex)
	var cells: Array[Vector2i] = []
	for offset in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		var cell := _map.local_to_map(at + offset)
		if not cells.has(cell):
			cells.append(cell)
	return cells


func _edges_of(cell: Vector2i) -> Array:
	if _edge_cache.has(cell):
		return _edge_cache[cell]
	var edges := []
	for shape in _shapes_of(cell):
		for i in shape.size():
			var a := _to_q(shape[i])
			var b := _to_q(shape[(i + 1) % shape.size()])
			if a != b:
				edges.append(Vector4i(a.x, a.y, b.x, b.y))
	_edge_cache[cell] = edges
	return edges


## The cell's collision polygons in the map's local space, wound the same way.
func _shapes_of(cell: Vector2i) -> Array:
	if _shape_cache.has(cell):
		return _shape_cache[cell]
	var shapes := []
	var data := _map.get_cell_tile_data(cell)
	if data != null:
		var center := _map.map_to_local(cell)
		for polygon in data.get_collision_polygons_count(0):
			var source := data.get_collision_polygon_points(0, polygon)
			if source.size() < 3:
				continue
			var shape := PackedVector2Array()
			for point in source:
				if data.transpose:
					point = Vector2(point.y, point.x)
				if data.flip_h:
					point.x = -point.x
				if data.flip_v:
					point.y = -point.y
				shape.append(center + point)
			var area := 0.0
			for i in shape.size():
				area += shape[i].cross(shape[(i + 1) % shape.size()])
			if area < 0.0:
				shape.reverse()
			shapes.append(shape)
	_shape_cache[cell] = shapes
	return shapes


func is_solid(point: Vector2) -> bool:
	var local := _from_global * point
	var cell := Vector2i(floori(local.x / _tile.x), floori(local.y / _tile.y))
	var kind: int = _cell_kinds.get(cell, -1)
	if kind == -1:
		kind = _cell_kind(cell)
		_cell_kinds[cell] = kind
	if kind != PARTIAL:
		return kind == FULL
	for shape in _shapes_of(cell):
		if Geometry2D.is_point_in_polygon(local, shape):
			return true
	return false


func _cell_kind(cell: Vector2i) -> int:
	var shapes := _shapes_of(cell)
	if shapes.is_empty():
		return EMPTY
	var area := 0.0
	for shape in shapes:
		for i in shape.size():
			area += shape[i].cross(shape[(i + 1) % shape.size()]) * 0.5
	return FULL if shapes.size() == 1 and absf(absf(area) - _tile.x * _tile.y) < 0.01 else PARTIAL


func _is_boundary(edge: Vector4i, cell: Vector2i) -> bool:
	var a := _to_px(Vector2i(edge.x, edge.y))
	var b := _to_px(Vector2i(edge.z, edge.w))
	var d := (b - a).normalized()
	var neighbour := _map.local_to_map((a + b) * 0.5 + Vector2(d.y, -d.x) * 0.5)
	if neighbour == cell:
		return true
	return not _edges_of(neighbour).has(Vector4i(edge.z, edge.w, edge.x, edge.y))


func _edge_length(edge: Vector4i) -> float:
	return _map.global_transform.basis_xform(_to_px(Vector2i(edge.z, edge.w)) - _to_px(Vector2i(edge.x, edge.y))).length()


func _to_q(local: Vector2) -> Vector2i:
	return Vector2i(roundi(local.x * Q), roundi(local.y * Q))


func _to_px(q: Vector2i) -> Vector2:
	return Vector2(q) / Q


func wrap_u(u: float) -> float:
	return fposmod(u, length) if closed else clampf(u, 0.0, length)


func wrap_s(s: float) -> float:
	return fposmod(s, body_length) if closed else clampf(s, 0.0, body_length)


func u_delta(from: float, to: float) -> float:
	var difference := to - from
	if closed:
		difference = fposmod(difference + length * 0.5, length) - length * 0.5
	return difference


func s_delta(from: float, to: float) -> float:
	var difference := to - from
	if closed:
		difference = fposmod(difference + body_length * 0.5, body_length) - body_length * 0.5
	return difference


func edge_at(u: float, hint: int = 0) -> int:
	var count := normals.size()
	var k := clampi(hint, 0, count - 1)
	while k > 0 and u < lengths[k]:
		k -= 1
	while k < count - 1 and u >= lengths[k + 1]:
		k += 1
	return k


func point_at(u: float, edge: int) -> Vector2:
	var a := points[edge]
	var b := points[(edge + 1) % points.size()]
	var span := lengths[edge + 1] - lengths[edge]
	return a.lerp(b, clampf((u - lengths[edge]) / span, 0.0, 1.0)) if span > 0.0 else a


## The edge normal, turned towards the neighbouring edge's within `blend` px of a corner so that lifted feet round it.
func lift_normal_at(u: float, edge: int, blend: float) -> Vector2:
	var count := normals.size()
	var normal := normals[edge]
	var into_edge := u - lengths[edge]
	var to_end := lengths[edge + 1] - u
	if into_edge < blend and (closed or edge > 0):
		normal = normal.lerp(normals[(edge - 1 + count) % count], 0.5 * (1.0 - into_edge / blend))
	elif to_end < blend and (closed or edge < count - 1):
		normal = normal.lerp(normals[(edge + 1) % count], 0.5 * (1.0 - to_end / blend))
	return normal.normalized()


func distance_to_outline(point: Vector2) -> float:
	var best := INF
	for k in normals.size():
		best = minf(best, _segment_distance(point, k))
	return best


func build_body_path(body_height: float) -> void:
	height = body_height
	var candidates := PackedVector2Array()
	var candidate_u := PackedFloat64Array()
	var count := normals.size()
	for k in count:
		var a := points[k]
		var b := points[(k + 1) % points.size()]
		var span := lengths[k + 1] - lengths[k]
		var n := normals[k]
		var samples := maxi(1, ceili(span / STEP))
		for j in samples:
			var f := float(j) / samples
			candidates.append(a.lerp(b, f) + n * body_height)
			candidate_u.append(lengths[k] + span * f)
		if k == count - 1 and not closed:
			candidates.append(b + n * body_height)
			candidate_u.append(lengths[k + 1])
			break
		var next := (k + 1) % count
		var d := (b - a) / span
		var next_d := (points[(next + 1) % points.size()] - points[next]).normalized()
		if d.cross(next_d) > 0.0001:
			var from_angle := n.angle()
			var sweep := wrapf(normals[next].angle() - from_angle, -PI, PI)
			var arc_steps := maxi(2, ceili(absf(sweep) * body_height / STEP))
			for j in range(0, arc_steps):
				candidates.append(b + Vector2.from_angle(from_angle + sweep * j / arc_steps) * body_height)
				candidate_u.append(lengths[k + 1])

	var kept := PackedVector2Array()
	var kept_u := PackedFloat64Array()
	var hint := 0
	for i in candidates.size():
		hint = edge_at(candidate_u[i], hint)
		if _distance_near(candidates[i], candidate_u[i], hint, body_height * 3.0 + 4.0) >= body_height - 0.01:
			kept.append(candidates[i])
			kept_u.append(candidate_u[i])

	var even := _resample(kept, kept_u)
	var smooth_points: PackedVector2Array = even[0]
	var smooth_u: PackedFloat64Array = even[1]
	var radii := _smoothing_radii(smooth_points)
	for pass_index in SMOOTH_PASSES:
		smooth_points = _box_points(smooth_points, radii)
		smooth_u = _box_values(smooth_u, radii)
	var final := _resample(smooth_points, smooth_u)
	body_points = final[0]
	body_u = final[1]
	body_length = final[2]

	var samples_count := body_points.size()
	body_angles.resize(samples_count)
	var previous_angle := 0.0
	for i in samples_count:
		var before := body_points[i - 1] if i > 0 else (body_points[samples_count - 1] if closed else body_points[0])
		var after := body_points[i + 1] if i < samples_count - 1 else (body_points[0] if closed else body_points[i])
		var angle := (after - before).angle()
		if i > 0:
			angle = previous_angle + wrapf(angle - previous_angle, -PI, PI)
		body_angles[i] = angle
		previous_angle = angle


## Each leg's rest place per body sample, `along` px of outline from the body's u and held at an outside corner hiding the face beyond.
func build_rest_offsets(along: Array[float]) -> void:
	_legs = along.size()
	var count := body_points.size()
	rest_offsets.resize(count * _legs)
	var hint := 0
	for i in count:
		hint = edge_at(wrap_u(body_u[i]), hint)
		for leg in _legs:
			var u := _visible_u(body_points[i], body_u[i] + along[leg], 1 if along[leg] > 0.0 else -1, hint)
			rest_offsets[i * _legs + leg] = u_delta(body_u[i], u) if closed else u - body_u[i]


func _visible_u(seen_from: Vector2, wanted: float, side: int, body_edge: int) -> float:
	var count := normals.size()
	var u := wrap_u(wanted)
	var edge := edge_at(u, body_edge)
	for n in count:
		if edge == body_edge or (seen_from - point_at(u, edge)).dot(normals[edge]) >= 1.0:
			return u
		var back := edge - side
		if not closed and (back < 0 or back >= count):
			return u
		edge = (back + count) % count
		u = lengths[edge + 1] - 0.01 if side > 0 else lengths[edge]
	return u


func rest_u(s: float, leg: int) -> float:
	var at := _sample_at(s)
	var i := int(at)
	var j := (i + 1) % body_points.size() if closed else mini(i + 1, body_points.size() - 1)
	return wrap_u(body_u_at(s) + lerpf(rest_offsets[i * _legs + leg], rest_offsets[j * _legs + leg], at - i))


func rest_places(s: float, out: PackedFloat64Array) -> void:
	var at := _sample_at(s)
	var i := int(at)
	var j := (i + 1) % body_points.size() if closed else mini(i + 1, body_points.size() - 1)
	var f := at - i
	var u := body_u_at(s)
	for leg in _legs:
		out[leg] = wrap_u(u + lerpf(rest_offsets[i * _legs + leg], rest_offsets[j * _legs + leg], f))


func _edges_near(u: float, edge: int, window: float) -> PackedInt32Array:
	var found := PackedInt32Array([edge])
	var count := normals.size()
	var k := edge
	for i in count - 1:
		k += 1
		if k >= count:
			if not closed:
				break
			k = 0
		var ahead := lengths[k] - u
		if closed:
			ahead = fposmod(ahead, length)
		if ahead > window:
			break
		found.append(k)
	k = edge
	for i in count - 1:
		k -= 1
		if k < 0:
			if not closed:
				break
			k = count - 1
		var behind := u - lengths[k + 1]
		if closed:
			behind = fposmod(behind, length)
		if behind > window or found.has(k):
			break
		found.append(k)
	return found


func _distance_near(point: Vector2, u: float, edge: int, window: float) -> float:
	var best := INF
	for k in _edges_near(u, edge, window):
		best = minf(best, _segment_distance(point, k))
	return best


func _segment_distance(point: Vector2, edge: int) -> float:
	var a := points[edge]
	var b := points[(edge + 1) % points.size()]
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b))


func _resample(source: PackedVector2Array, source_u: PackedFloat64Array) -> Array:
	var count := source.size()
	var segments := count if closed else count - 1
	var cumulative := PackedFloat64Array()
	cumulative.resize(segments + 1)
	cumulative[0] = 0.0
	for i in segments:
		cumulative[i + 1] = cumulative[i] + source[i].distance_to(source[(i + 1) % count])
	var total := cumulative[segments]
	var samples := maxi(2, roundi(total / STEP))
	var spacing := total / samples
	var out_points := PackedVector2Array()
	var out_u := PackedFloat64Array()
	var j := 0
	for i in (samples if closed else samples + 1):
		var at := i * spacing
		while j < segments - 1 and cumulative[j + 1] < at:
			j += 1
		var span := cumulative[j + 1] - cumulative[j]
		var f := clampf((at - cumulative[j]) / span, 0.0, 1.0) if span > 0.0 else 0.0
		var next := (j + 1) % count
		var u_next := source_u[next] + (length if closed and next == 0 else 0.0)
		out_points.append(source[j].lerp(source[next], f))
		out_u.append(lerpf(source_u[j], u_next, f))
	return [out_points, out_u, total]


## Wider smoothing around the sharp turns that inside corners leave, so the body rounds them as gently as outside ones.
func _smoothing_radii(source: PackedVector2Array) -> PackedInt32Array:
	var count := source.size()
	var corners: Array[int] = []
	for i in count:
		if not closed and (i == 0 or i == count - 1):
			continue
		var before := source[(i - 1 + count) % count]
		var after := source[(i + 1) % count]
		var turn := absf((source[i] - before).angle_to(after - source[i]))
		if turn > SHARP_TURN:
			corners.append(i)
	var radii := PackedInt32Array()
	radii.resize(count)
	for i in count:
		var nearest := INF
		for corner in corners:
			var gap := absi(i - corner)
			if closed:
				gap = mini(gap, count - gap)
			nearest = minf(nearest, gap)
		var weight := clampf(1.0 - nearest / FILLET_REACH, 0.0, 1.0)
		radii[i] = roundi(lerpf(SMOOTH_RADIUS, FILLET_RADIUS, weight))
	return radii


func _box_points(source: PackedVector2Array, radii: PackedInt32Array) -> PackedVector2Array:
	var count := source.size()
	var out := PackedVector2Array()
	out.resize(count)
	for i in count:
		var radius := radii[i] if closed else mini(radii[i], mini(i, count - 1 - i))
		var sum := Vector2.ZERO
		for offset in range(-radius, radius + 1):
			sum += source[(i + offset + count) % count]
		out[i] = sum / (radius * 2 + 1)
	return out


func _box_values(source: PackedFloat64Array, radii: PackedInt32Array) -> PackedFloat64Array:
	var count := source.size()
	var out := PackedFloat64Array()
	out.resize(count)
	for i in count:
		var radius := radii[i] if closed else mini(radii[i], mini(i, count - 1 - i))
		var sum := 0.0
		for offset in range(-radius, radius + 1):
			var index := i + offset
			var value := source[(index + count) % count]
			if closed and index < 0:
				value -= length
			elif closed and index >= count:
				value += length
			sum += value
		out[i] = sum / (radius * 2 + 1)
	return out


func _sample_at(s: float) -> float:
	var count := body_points.size()
	if closed:
		return fposmod(s / body_length * count, count)
	return clampf(s / body_length * (count - 1), 0.0, count - 1)


func body_point(s: float) -> Vector2:
	var at := _sample_at(s)
	var i := int(at)
	var j := (i + 1) % body_points.size() if closed else mini(i + 1, body_points.size() - 1)
	return body_points[i].lerp(body_points[j], at - i)


func body_angle(s: float) -> float:
	var at := _sample_at(s)
	var i := int(at)
	var j := (i + 1) % body_points.size() if closed else mini(i + 1, body_points.size() - 1)
	return lerp_angle(body_angles[i], body_angles[j], at - i)


func body_u_at(s: float) -> float:
	var at := _sample_at(s)
	var i := int(at)
	var count := body_points.size()
	var j := (i + 1) % count if closed else mini(i + 1, count - 1)
	var u_j := body_u[j] + (length if closed and j < i else 0.0)
	return wrap_u(lerpf(body_u[i], u_j, at - i))


func s_at_u(u: float) -> float:
	var count := body_u.size()
	var spacing := body_length / (count if closed else count - 1)
	var target := body_u[0] + fposmod(u - body_u[0], length) if closed else u
	if target <= body_u[0]:
		return 0.0
	if target >= body_u[count - 1]:
		if not closed:
			return body_length
		var wrap_span := body_u[0] + length - body_u[count - 1]
		var f_end := (target - body_u[count - 1]) / wrap_span if wrap_span > 0.0 else 0.0
		return (count - 1 + f_end) * spacing
	var low := 0
	var high := count - 1
	while high - low > 1:
		var middle := int((low + high) / 2.0)
		if body_u[middle] <= target:
			low = middle
		else:
			high = middle
	var span := body_u[high] - body_u[low]
	var f := (target - body_u[low]) / span if span > 0.0 else 0.0
	return (low + f) * spacing
