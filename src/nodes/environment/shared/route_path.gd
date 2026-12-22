class_name RoutePath
extends RefCounted

var corners: PackedVector2Array
var loop: bool
var total: float = 0.0

var _lengths: PackedFloat64Array = PackedFloat64Array()


func _init(route: PackedVector2Array, closed: bool) -> void:
	corners = route
	loop = closed
	var count := corners.size() if loop else corners.size() - 1
	for i in maxi(count, 0):
		total += corners[i].distance_to(corners[(i + 1) % corners.size()])
		_lengths.append(total)


static func from_node(owner: Node, fallback: PackedVector2Array) -> PackedVector2Array:
	var path := owner.get_node_or_null("Path2D") as Path2D
	if path == null:
		for child in owner.get_children():
			if child is Path2D:
				path = child
	if path == null or path.curve == null or path.curve.point_count < 2:
		return fallback
	var result := PackedVector2Array()
	for i in path.curve.point_count:
		result.append(path.transform * path.curve.get_point_position(i))
	return result


func cycle_length() -> float:
	return total if loop else total * 2.0


func distance_at(start_fraction: float, travelled: float) -> float:
	var cycle := cycle_length()
	if cycle <= 0.0:
		return 0.0
	var distance := fposmod(start_fraction * cycle + travelled, cycle)
	if not loop and distance > total:
		distance = cycle - distance
	return distance


func point_at(distance: float) -> Vector2:
	for i in _lengths.size():
		if distance <= _lengths[i] or i == _lengths.size() - 1:
			var before := _lengths[i - 1] if i > 0 else 0.0
			var span := _lengths[i] - before
			var weight := 0.0 if span <= 0.0 else clampf((distance - before) / span, 0.0, 1.0)
			return corners[i].lerp(corners[(i + 1) % corners.size()], weight)
	return corners[0] if not corners.is_empty() else Vector2.ZERO


## how far along the route its nearest point is
func nearest(point: Vector2) -> float:
	var best := INF
	var found := 0.0
	for i in _lengths.size():
		var from := corners[i]
		var on_leg := Geometry2D.get_closest_point_to_segment(point, from, corners[(i + 1) % corners.size()])
		var off := on_leg.distance_squared_to(point)
		if off < best:
			best = off
			found = (_lengths[i - 1] if i > 0 else 0.0) + from.distance_to(on_leg)
	return found
