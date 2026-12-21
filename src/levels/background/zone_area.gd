class_name ZoneArea
extends RefCounted
## An area made of rectangles that may touch or overlap.


## the parts and every rectangle two of them span together, so the seam between neighbours is no edge
static func merged(parts: Array[Rect2]) -> Array[Rect2]:
	var list: Array[Rect2] = parts.duplicate()
	var i := 0
	while i < list.size():
		for j in i:
			for axis: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
				var span := _span(list[i], list[j], axis)
				if span.has_area() and not list.any(func(rect: Rect2) -> bool: return rect.encloses(span)):
					list.append(span)
		i += 1
	return list


## px from a point to the nearest edge, negative outside
static func depth_in(rects: Array[Rect2], point: Vector2) -> float:
	var depth := -ViewQuad.FAR_AWAY
	for rect in rects:
		var from_start := point - rect.position
		var from_end := rect.end - point
		depth = maxf(depth, minf(minf(from_start.x, from_end.x), minf(from_start.y, from_end.y)))
	return depth


# runs through both along the axis, without area when they do not meet
static func _span(a: Rect2, b: Rect2, axis: int) -> Rect2:
	if maxf(a.position[axis], b.position[axis]) > minf(a.end[axis], b.end[axis]):
		return Rect2()
	var across := 1 - axis
	var start := a.position.min(b.position)
	var end := a.end.max(b.end)
	start[across] = maxf(a.position[across], b.position[across])
	end[across] = minf(a.end[across], b.end[across])
	return Rect2(start, end - start)
