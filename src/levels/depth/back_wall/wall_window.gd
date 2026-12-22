class_name WallWindow
extends Sprite2D
## Opens the back wall of a place with a light. It belongs right under Depth, at the spot where it is seen with the camera in front of it.
## Solid texels of its picture are the frame, faint ones (alpha a quarter) the opening, the wall stays under empty ones.

const FAINT := 0.1
const SOLID := 0.5
const SAMPLES := 4

## px of wall broken away when it has no picture
@export var broken := Vector2(96.0, 64.0)


func _ready() -> void:
	hide()


## takes the cells one can look through out of a wall, which has a texel per cell
func cut(wall: Image, grid: SolidGrid, wall_scale: float) -> void:
	var here := grid.cell_at(global_position)
	if not grid.has_cell(here) or wall.get_pixelv(here - grid.first_cell).r < 0.5:
		push_warning("%s hangs where no back wall stands" % get_path())
	var picture := texture.get_image() if texture != null else null
	var half := broken * 0.5 if picture == null else Vector2(picture.get_size()) * 0.5 / wall_scale
	var first := grid.cell_at(global_position - half)
	var last := grid.cell_at(global_position + half)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if grid.has_cell(cell) and _is_open(grid.cell_rect(cell), picture, wall_scale):
				wall.set_pixelv(cell - grid.first_cell, Color.BLACK)


## one sees through more than half of an area
func _is_open(area: Rect2, picture: Image, wall_scale: float) -> bool:
	var open := 0
	for y in SAMPLES:
		for x in SAMPLES:
			var away := area.position + area.size * (Vector2(x, y) + Vector2.ONE * 0.5) / SAMPLES - global_position
			if picture == null:
				open += int(absf(away.x) < broken.x * 0.5 and absf(away.y) < broken.y * 0.5)
				continue
			var at := Vector2i((away * wall_scale + Vector2(picture.get_size()) * 0.5).floor())
			if Rect2i(Vector2i.ZERO, picture.get_size()).has_point(at):
				var alpha := picture.get_pixelv(at).a
				open += int(alpha >= FAINT and alpha < SOLID)
	return open * 2 > SAMPLES * SAMPLES
