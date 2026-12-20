class_name PixelGrid
extends RefCounted
## Drawing on a figure's own coarse pixel grid: sprites are placed on whole cells and limbs are pixel lines between
## cells, so the figure keeps one pixel size and nothing is rotated. Facing mirrors the grid about its origin.
## Drawing goes to a canvas, another grid may record the cells instead.

var _canvas: CanvasItem


func _init(canvas: CanvasItem = null) -> void:
	_canvas = canvas


func begin(origin: Vector2, facing: float, pixel: float) -> void:
	_canvas.draw_set_transform(origin, 0.0, Vector2(facing * pixel, pixel))


func end() -> void:
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func sprite(texture: Texture2D, at: Vector2i, tint := Color.WHITE) -> void:
	_canvas.draw_texture(texture, Vector2(at), tint)


func fill(cells: Rect2i, color: Color) -> void:
	_canvas.draw_rect(Rect2(cells), color)


## A limb over the given cells, width cells wide, outlined by one cell of edge. A clear colour skips that pass, so
## the outline can go behind a sprite and the fill over it.
func limb(cells: Array[Vector2i], width: int, fill_color: Color, edge: Color) -> void:
	var left := -(width / 2)
	if edge.a > 0.0:
		for c in cells:
			fill(Rect2i(c.x + left - 1, c.y - 1, width + 2, 3), edge)
	if fill_color.a > 0.0:
		for c in cells:
			fill(Rect2i(c.x + left, c.y, width, 1), fill_color)


## The cell a world point falls in.
static func cell(point: Vector2, origin: Vector2, facing: float, pixel: float) -> Vector2i:
	var local := (point - origin) / pixel
	return Vector2i(floori(local.x * facing), floori(local.y))


## Cells along the joints. Side by side steps keep a one cell wide line in one piece.
static func path(joints: Array[Vector2i], side_by_side := false) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [joints[0]]
	for i in joints.size() - 1:
		var line := cells_between(joints[i], joints[i + 1], side_by_side)
		cells.append_array(line.slice(1))
	return cells


static func cells_between(a: Vector2i, b: Vector2i, side_by_side := false) -> Array[Vector2i]:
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
		var step := Vector2i.ZERO
		if twice >= dy:
			error += dy
			step.x = sx
		if twice <= dx:
			error += dx
			step.y = sy
		if side_by_side and step.x != 0 and step.y != 0:
			cells.append(at + (Vector2i(step.x, 0) if dx >= -dy else Vector2i(0, step.y)))
		at += step
	return cells
