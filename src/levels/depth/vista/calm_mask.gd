class_name CalmMask
extends RefCounted

const AROUND := 10.0
const ABOVE := 34.0
const SOFT := 4

# the vistas of one level ask for the same mask
static var _painted := WeakRef.new()
static var _painted_from: Array = []


static func paint(grid: SolidGrid, seen: Array[Rect2]) -> ImageTexture:
	var asked := [grid.cells(), grid.world_origin, seen]
	var mask := _painted.get_ref() as ImageTexture
	if mask != null and asked == _painted_from:
		return mask
	var image := Image.create_empty(grid.size.x, grid.size.y, false, Image.FORMAT_R8)
	for rect in seen:
		var wide := rect.grow_individual(AROUND, ABOVE, AROUND, AROUND)
		var from := grid.cell_at(wide.position) - grid.first_cell
		var to := grid.cell_at(wide.end) - grid.first_cell
		image.fill_rect(Rect2i(from, to - from + Vector2i.ONE), Color.WHITE)
	# scaled small and large again to blur it
	image.resize(ceili(grid.size.x / float(SOFT)), ceili(grid.size.y / float(SOFT)), Image.INTERPOLATE_LANCZOS)
	image.resize(grid.size.x, grid.size.y, Image.INTERPOLATE_CUBIC)
	mask = ImageTexture.create_from_image(image)
	_painted = weakref(mask)
	_painted_from = asked
	return mask
