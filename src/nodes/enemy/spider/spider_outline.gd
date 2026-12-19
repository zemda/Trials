class_name SpiderOutline
extends SpiderTiles
## The outline of the tiles a spider walks, measured along it as u.

const MAX_EDGES := 4096

var closed := false
var points := PackedVector2Array()
var normals := PackedVector2Array()
var lengths := PackedFloat64Array()
var length := 0.0
var start_u := 0.0


## Traces `reach` px of outline to each side of the point nearest to `near`; false when no outline is within `snap_distance`.
func trace(map: TileMapLayer, near: Vector2, reach: float, snap_distance: float) -> bool:
	_use_map(map)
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


func wrap_u(u: float) -> float:
	return fposmod(u, length) if closed else clampf(u, 0.0, length)


func u_delta(from: float, to: float) -> float:
	var difference := to - from
	if closed:
		difference = fposmod(difference + length * 0.5, length) - length * 0.5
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


## The outline point straight along `way` within `most` px, on a face turned against it: x is its u, or -1.
func vertical_hit(from: Vector2, way: Vector2, most: float, facing: float) -> Vector2:
	var best := Vector2(-1.0, INF)
	for k in normals.size():
		var a := points[k]
		var b := points[(k + 1) % points.size()]
		if absf(b.x - a.x) < 0.001 or from.x < minf(a.x, b.x) or from.x > maxf(a.x, b.x):
			continue
		if normals[k].dot(way) > -facing:
			continue
		var f := (from.x - a.x) / (b.x - a.x)
		var y := lerpf(a.y, b.y, f)
		var distance := (y - from.y) * way.y
		if distance > 0.0 and distance <= most and distance < best.y:
			best = Vector2(lengths[k] + a.distance_to(b) * f, distance)
	return best
