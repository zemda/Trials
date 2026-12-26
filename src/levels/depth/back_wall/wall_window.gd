class_name WallWindow
extends Sprite2D
## solid texels are the frame, alpha a quarter is the opening, the wall stays under empty ones

const FAINT := 0.1
const SOLID := 0.5
const SAMPLES := 4

## px of wall broken away when it has no picture
@export var broken := Vector2(96.0, 64.0)


func _ready() -> void:
	hide()


func cut(wall: Image, grid: SolidGrid, wall_scale: float, read: Dictionary[Texture2D, Image]) -> void:
	var here := grid.cell_at(global_position)
	if not grid.has_cell(here) or wall.get_pixelv(here - grid.first_cell).r < 0.5:
		push_warning("%s hangs where no back wall stands" % get_path())
	if texture != null and not read.has(texture):
		read[texture] = texture.get_image()
	var picture: Image = read[texture] if texture != null else null
	var half := broken * 0.5 if picture == null else Vector2(picture.get_size()) * 0.5 / wall_scale
	var first := grid.cell_at(global_position - half)
	var last := grid.cell_at(global_position + half)
	var samples := PackedVector2Array()
	for y in SAMPLES:
		for x in SAMPLES:
			samples.append(Vector2.ONE * SolidGrid.TILE * (Vector2(x, y) + Vector2.ONE * 0.5) / SAMPLES)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if grid.has_cell(cell) and _is_open(grid.cell_rect(cell).position, samples, picture, wall_scale):
				wall.set_pixelv(cell - grid.first_cell, Color.BLACK)


func _is_open(corner: Vector2, samples: PackedVector2Array, picture: Image, wall_scale: float) -> bool:
	var centre := global_position
	var size := Vector2i.ZERO if picture == null else picture.get_size()
	var pixels := Rect2i(Vector2i.ZERO, size)
	var middle := Vector2(size) * 0.5
	var half := broken * 0.5
	var open := 0
	for sample in samples:
		var away := corner + sample - centre
		if picture == null:
			open += int(absf(away.x) < half.x and absf(away.y) < half.y)
		else:
			var at := Vector2i((away * wall_scale + middle).floor())
			if pixels.has_point(at):
				var alpha := picture.get_pixelv(at).a
				open += int(alpha >= FAINT and alpha < SOLID)
	return open * 2 > samples.size()
