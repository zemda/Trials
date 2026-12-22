class_name ThreadCut
extends RefCounted
## The geometry of a thread that is cut or torn short.


static func crosses(a: Vector2, b: Vector2, box: Rect2) -> bool:
	if box.has_point(a) or box.has_point(b):
		return true
	var corners: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false


## pulls the points outside of from and to, both shares of the whole, onto the ends between
static func shorten(points: PackedVector2Array, from: float, to: float) -> PackedVector2Array:
	var last_index := points.size() - 1
	var first := from * last_index
	var last := to * last_index
	var head := points[int(first)].lerp(points[mini(int(first) + 1, last_index)], fposmod(first, 1.0))
	var tail := points[int(last)].lerp(points[mini(int(last) + 1, last_index)], fposmod(last, 1.0))
	for i in points.size():
		if i <= first:
			points[i] = head
		elif i >= last:
			points[i] = tail
	return points
