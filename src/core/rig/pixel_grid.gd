extends RefCounted
## Drawing on a figure's own coarse pixel grid: sprites are placed on whole cells and limbs are pixel lines between
## cells, so the figure keeps one pixel size and nothing is rotated. Facing mirrors the grid about its origin.


static func begin(canvas: CanvasItem, origin: Vector2, facing: float, pixel: float) -> void:
	canvas.draw_set_transform(origin, 0.0, Vector2(facing * pixel, pixel))


## The cell a world point falls in.
static func cell(point: Vector2, origin: Vector2, facing: float, pixel: float) -> Vector2i:
	var local := (point - origin) / pixel
	return Vector2i(floori(local.x * facing), floori(local.y))


static func sprite(canvas: CanvasItem, texture: Texture2D, at: Vector2i, tint := Color.WHITE) -> void:
	canvas.draw_texture(texture, Vector2(at), tint)


## A limb through the given cells, width cells wide, outlined by one cell of edge. A clear colour skips that pass, so
## the outline can go behind a sprite and the fill over it. Round ends draw the first and last rows narrower.
static func limb(canvas: CanvasItem, joints: Array[Vector2i], width: int, fill: Color, edge: Color,
		round_ends := false) -> void:
	var cells: Array[Vector2i] = []
	for i in joints.size() - 1:
		cells.append_array(cells_between(joints[i], joints[i + 1]))
	for pass_fill in [false, true]:
		var color: Color = fill if pass_fill else edge
		if color.a <= 0.0:
			continue
		for k in cells.size():
			var row := width - 2 if round_ends and (k == 0 or k == cells.size() - 1) else width
			var c := cells[k]
			if pass_fill:
				canvas.draw_rect(Rect2(c.x - row / 2, c.y, row, 1), color)
			else:
				canvas.draw_rect(Rect2(c.x - row / 2 - 1, c.y - 1, row + 2, 3), color)


static func cells_between(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var error := dx + dy
	var at := a
	while true:
		cells.append(at)
		if at == b:
			break
		var twice := 2 * error
		if twice >= dy:
			error += dy
			at.x += sx
		if twice <= dx:
			error += dx
			at.y += sy
	return cells
