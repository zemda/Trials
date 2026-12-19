class_name SpiderSurface
extends SpiderOutline
## The smooth path the body follows over the outline, measured along it as s, and where each leg rests along it.

const STEP := 1.0
const SMOOTH_RADIUS := 2.0
const FILLET_RADIUS := 12.0
const FILLET_REACH := 18.0
const SHARP_TURN := 0.35
const SMOOTH_PASSES := 3

var body_points := PackedVector2Array()
var body_angles := PackedFloat64Array()
var body_u := PackedFloat64Array()
var body_length := 0.0
var rest_offsets := PackedFloat64Array()

var _legs := 0


func build_body_path(body_height: float) -> void:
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


func s_delta(from: float, to: float) -> float:
	var difference := to - from
	if closed:
		difference = fposmod(difference + body_length * 0.5, body_length) - body_length * 0.5
	return difference
