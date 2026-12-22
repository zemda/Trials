class_name SupportRule
extends PropRule

@export var min_length := 3
## Longest platform that gets propped up, in cells, 0 for any.
@export var max_length := 0
## Only platforms at most this many cells thick get propped up.
@export var max_thickness := 3
## How far down the ground may be, in cells.
@export var max_drop := 12
@export var min_drop := 1
@export var spacing := 6
## For wide pieces: one under the middle, a long platform gets one every spacing cells.
@export var centred := false


func place(context: DepthContext, into: PropLayer) -> void:
	var undersides := context.grid.edge(Vector2i.DOWN)
	var first := 0
	for i in undersides.size():
		if i + 1 < undersides.size() and undersides[i + 1] == undersides[i] + Vector2i.RIGHT:
			continue
		if not await into.pacer.pace():
			return
		_prop_run(context, into, undersides[first].x, undersides[i].x, undersides[i].y)
		first = i + 1


func _prop_run(context: DepthContext, into: PropLayer, first: int, last: int, row: int) -> void:
	var length := last - first + 1
	if length < min_length or (max_length > 0 and length > max_length) or not _thin(context.grid, first, last, row):
		return
	for spot in _spots(first, last):
		var cell := Vector2i(floori(spot), row)
		var drop := context.grid.free_cells(cell + Vector2i.DOWN, Vector2i.DOWN, max_drop - 1)
		var under := context.grid.cell_rect(cell)
		if drop < min_drop or not allowed(context, under.end) or not picked(cell):
			continue
		var support := into.spawn(scene, Vector2(under.position.x + (spot - cell.x) * SolidGrid.TILE, under.end.y))
		support.set("length", float(drop * SolidGrid.TILE))


# where the pieces stand along a run, in cells
func _spots(first: int, last: int) -> Array[float]:
	var spots: Array[float] = []
	if centred:
		var length := last - first + 1
		var count := maxi(roundi(float(length) / spacing), 1)
		for i in count:
			spots.append(first + (i + 0.5) * length / count)
		return spots
	for x: int in [first + 1, last - 1] + range(first + spacing, last - floori(spacing / 2.0), spacing):
		spots.append(x + 0.5)
	return spots


func _thin(grid: SolidGrid, first: int, last: int, row: int) -> bool:
	for x in [first, floori((first + last) / 2.0), last]:
		var depth := 0
		while grid.is_solid(Vector2i(x, row - depth)):
			depth += 1
			if depth > max_thickness:
				return false
	return true
