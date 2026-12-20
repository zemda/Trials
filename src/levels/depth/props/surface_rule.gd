class_name SurfaceRule
extends PropRule

enum Side { UNDER_CEILING, ON_GROUND }

@export var side := Side.UNDER_CEILING
## Free cells needed in front of the surface before a prop goes there.
@export var clearance := 3
## Only surfaces of rock at most this many cells deep, 0 for any.
@export var max_thickness := 0
## Only surfaces of rock at least this many cells deep, so nothing sits on a thin floating platform.
@export var min_thickness := 0
## Cells to each side that must carry the same clear surface, so a wide piece never pokes past an edge or into a wall. Pieces then keep a full width apart.
@export var half_span := 0


func place(context: DepthContext, into: PropLayer) -> void:
	var grid := context.grid
	var area := grid.cells()
	var away := Vector2i.DOWN if side == Side.UNDER_CEILING else Vector2i.UP
	for y in range(area.position.y, area.end.y):
		if not await into.pacer.pace():
			return
		for x in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			if not grid.is_solid(cell) or not _clear(grid, cell, away) or not _thin(grid, cell, away) or not _deep(grid, cell, away) or not _spans(grid, cell, away) or not _faces_play(grid, cell, away) or not picked(cell):
				continue
			var rect := grid.cell_rect(cell)
			var anchor := Vector2(rect.get_center().x, rect.end.y if away == Vector2i.DOWN else rect.position.y)
			if allowed(context, anchor + Vector2(away)) and into.claim(_footprint(cell)):
				_keep_if_clear(into.spawn(scene, anchor))


func _clear(grid: SolidGrid, cell: Vector2i, away: Vector2i) -> bool:
	for d in range(1, clearance + 1):
		if grid.is_solid(cell + away * d):
			return false
	return true


func _spans(grid: SolidGrid, cell: Vector2i, away: Vector2i) -> bool:
	if half_span <= 0:
		return true
	if posmod(cell.x, half_span * 2 + 1) != 0:
		return false
	for reach in range(1, half_span + 1):
		for side: int in [-1, 1]:
			var beside := cell + Vector2i(side * reach, 0)
			if not grid.is_solid(beside) or not _clear(grid, beside, away):
				return false
	return true


# a piece that would start out faded over a checkpoint, a hook or a hazard is not worth placing
func _keep_if_clear(prop: Node2D) -> void:
	var piece := prop as ForegroundFade
	if piece != null and piece.is_covered():
		piece.free()


# the underside of the lowest rock looks at nothing the camera ever shows
func _faces_play(grid: SolidGrid, cell: Vector2i, away: Vector2i) -> bool:
	if away != Vector2i.DOWN:
		return true
	for y in range(cell.y + clearance + 1, grid.cells().end.y):
		if grid.is_solid(Vector2i(cell.x, y)):
			return true
	return false


func _footprint(cell: Vector2i) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for x in range(cell.x - half_span, cell.x + half_span + 1):
		cells.append(Vector3i(x, cell.y, side))
	return cells


func _thin(grid: SolidGrid, cell: Vector2i, away: Vector2i) -> bool:
	if max_thickness <= 0:
		return true
	for d in range(1, max_thickness + 1):
		if not grid.is_solid(cell - away * d):
			return true
	return false


func _deep(grid: SolidGrid, cell: Vector2i, away: Vector2i) -> bool:
	for d in range(1, min_thickness):
		if not grid.is_solid(cell - away * d):
			return false
	return true
