class_name CalmMask
extends RefCounted

const AROUND := 10.0
const ABOVE := 34.0
const SOFT := 4


static func paint(grid: SolidGrid, seen: Array[Rect2]) -> ImageTexture:
	var image := Image.create_empty(grid.size.x, grid.size.y, false, Image.FORMAT_R8)
	for rect in seen:
		var wide := rect.grow_individual(AROUND, ABOVE, AROUND, AROUND)
		var from := grid.cell_at(wide.position) - grid.first_cell
		var to := grid.cell_at(wide.end) - grid.first_cell
		image.fill_rect(Rect2i(from, to - from + Vector2i.ONE), Color.WHITE)
	# scaled small and large again to blur it
	image.resize(ceili(grid.size.x / float(SOFT)), ceili(grid.size.y / float(SOFT)), Image.INTERPOLATE_LANCZOS)
	image.resize(grid.size.x, grid.size.y, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(image)
