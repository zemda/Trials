class_name LandingSpots
extends RefCounted

## how far the strip along a walkable edge reaches to both sides of it
const EDGE := 8.0

# first and last column of every walkable run, by row
var _runs: Dictionary[int, Array] = {}


static func from_cells(solid: Dictionary) -> LandingSpots:
	var spots := LandingSpots.new()
	for cell: Vector2i in solid:
		if not _is_top(solid, cell) or _is_top(solid, cell + Vector2i.LEFT):
			continue
		var last := cell.x
		while _is_top(solid, Vector2i(last + 1, cell.y)):
			last += 1
		if not spots._runs.has(cell.y):
			spots._runs[cell.y] = []
		spots._runs[cell.y].append(Vector2i(cell.x, last))
	return spots


func collect(area: Rect2, into: Array[Rect2]) -> void:
	for row in range(floori(area.position.y / SolidGrid.TILE), floori(area.end.y / SolidGrid.TILE) + 1):
		if not _runs.has(row):
			continue
		for run: Vector2i in _runs[row]:
			var from := maxf(run.x * SolidGrid.TILE, area.position.x)
			var to := minf((run.y + 1) * SolidGrid.TILE, area.end.x)
			if from < to:
				into.append(Rect2(from, row * SolidGrid.TILE - EDGE, to - from, 2.0 * EDGE))


func collect_all(into: Array[Rect2]) -> void:
	for row in _runs:
		for run: Vector2i in _runs[row]:
			into.append(Rect2(run.x * SolidGrid.TILE, row * SolidGrid.TILE - EDGE, (run.y + 1 - run.x) * SolidGrid.TILE, 2.0 * EDGE))


static func _is_top(solid: Dictionary, cell: Vector2i) -> bool:
	return solid.has(cell) and not solid.has(cell + Vector2i.UP)
