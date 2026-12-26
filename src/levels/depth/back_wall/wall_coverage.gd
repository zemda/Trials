class_name WallCoverage
extends RefCounted

var reach := 4


func build(context: DepthContext) -> Image:
	var grid := context.grid
	var bytes := grid.fade_from(true, reach)
	var width := grid.size.x
	var zones := ([] as Array[Rect2]) if context.background == null else context.background.bounded_zones()
	# rows that cross the same zones have their wall in the same stretches
	var crossing: Dictionary[Array, Array] = {}
	var none := PackedByteArray()
	none.resize(width)
	none.fill(0)
	var covered := PackedByteArray()
	for y in grid.size.y:
		var row_y := grid.world_origin.y + (y + 0.5) * SolidGrid.TILE
		var crossed := zones.map(func(zone: Rect2) -> bool: return row_y >= zone.position.y and row_y < zone.end.y)
		if not crossing.has(crossed):
			crossing[crossed] = _walled_stretches(context, row_y)
		var done := 0
		for stretch: Vector2i in crossing[crossed]:
			covered.append_array(none.slice(0, stretch.x - done))
			covered.append_array(bytes.slice(y * width + stretch.x, y * width + stretch.y))
			done = stretch.y
		covered.append_array(none.slice(0, width - done))
	return grid.to_image(covered)


func _walled_stretches(context: DepthContext, row_y: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var from := -1
	for x in context.grid.size.x + 1:
		var walled := x < context.grid.size.x and context.is_walled(Vector2(context.grid.world_origin.x + (x + 0.5) * SolidGrid.TILE, row_y))
		if walled and from < 0:
			from = x
		elif not walled and from >= 0:
			found.append(Vector2i(from, x))
			from = -1
	return found
