extends "res://core/rig/pixel_grid.gd"
## Records which cells a painter leaves white instead of drawing them, to check the figure's shape.

const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var white := {}

var _images := {}


func begin(_origin: Vector2, _facing: float, _pixel: float) -> void:
	pass


func end() -> void:
	pass


func sprite(texture: Texture2D, at: Vector2i, tint := Color.WHITE) -> void:
	if not _images.has(texture):
		var loaded := texture.get_image()
		if loaded.is_compressed():
			loaded.decompress()
		_images[texture] = loaded
	var image: Image = _images[texture]
	for y in image.get_height():
		for x in image.get_width():
			_paint(at + Vector2i(x, y), image.get_pixel(x, y) * tint)


func fill(cells: Rect2i, color: Color) -> void:
	for y in range(cells.position.y, cells.end.y):
		for x in range(cells.position.x, cells.end.x):
			_paint(Vector2i(x, y), color)


## The white cells in pieces that touch side by side.
func pieces() -> Array[Array]:
	var left := white.duplicate()
	var found: Array[Array] = []
	while not left.is_empty():
		var start: Vector2i = left.keys()[0]
		left.erase(start)
		var piece: Array[Vector2i] = [start]
		var next := 0
		while next < piece.size():
			for offset in NEIGHBOURS:
				var cell: Vector2i = piece[next] + offset
				if left.has(cell):
					left.erase(cell)
					piece.append(cell)
			next += 1
		found.append(piece)
	return found


## The white cells as text, # for the biggest piece and o for the loose ones.
func picture() -> String:
	var area := Rect2i(white.keys()[0], Vector2i.ONE)
	for cell in white:
		area = area.expand(cell)
	var all := pieces()
	all.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	var rows := PackedStringArray()
	for y in range(area.position.y, area.end.y + 1):
		var row := ""
		for x in range(area.position.x, area.end.x + 1):
			var cell := Vector2i(x, y)
			row += "." if not white.has(cell) else ("#" if all[0].has(cell) else "o")
		rows.append(row)
	return "\n".join(rows)


func _paint(cell: Vector2i, color: Color) -> void:
	if color.a < 0.5:
		return
	if color.v > 0.5:
		white[cell] = true
	else:
		white.erase(cell)
