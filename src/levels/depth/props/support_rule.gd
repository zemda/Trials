class_name SupportRule
extends PropRule

@export var min_length := 3
## Only platforms at most this many cells thick get propped up.
@export var max_thickness := 3
## How far down the ground may be, in cells.
@export var max_drop := 12
@export var spacing := 6


func place(context: DepthContext, into: PropLayer) -> void:
	var grid := context.grid
	var area := grid.cells()
	for y in range(area.position.y, area.end.y):
		if not await into.pacer.pace():
			return
		var x := area.position.x
		while x < area.end.x:
			if not _underside(grid, Vector2i(x, y)):
				x += 1
				continue
			var start := x
			while x < area.end.x and _underside(grid, Vector2i(x, y)):
				x += 1
			_prop_run(context, into, start, x - 1, y)


func _underside(grid: SolidGrid, cell: Vector2i) -> bool:
	return grid.is_solid(cell) and not grid.is_solid(cell + Vector2i.DOWN)


func _prop_run(context: DepthContext, into: PropLayer, first: int, last: int, row: int) -> void:
	if last - first + 1 < min_length or not _thin(context.grid, first, last, row):
		return
	var columns: Array[int] = [first + 1, last - 1]
	for x in range(first + spacing, last - floori(spacing / 2.0), spacing):
		columns.append(x)
	for x in columns:
		var drop := _drop(context.grid, Vector2i(x, row))
		var top := context.grid.cell_rect(Vector2i(x, row)).end
		if drop <= 0 or not allowed(context, top) or not picked(Vector2i(x, row)):
			continue
		var support := into.spawn(scene, Vector2(top.x - SolidGrid.TILE * 0.5, top.y))
		support.set("length", float(drop * SolidGrid.TILE))


func _thin(grid: SolidGrid, first: int, last: int, row: int) -> bool:
	for x in [first, floori((first + last) / 2.0), last]:
		var depth := 0
		while grid.is_solid(Vector2i(x, row - depth)):
			depth += 1
			if depth > max_thickness:
				return false
	return true


func _drop(grid: SolidGrid, under: Vector2i) -> int:
	for d in range(1, max_drop + 1):
		if grid.is_solid(under + Vector2i(0, d)):
			return d - 1
	return 0
