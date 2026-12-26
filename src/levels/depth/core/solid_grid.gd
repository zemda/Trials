class_name SolidGrid
extends RefCounted

const TILE := 16

var first_cell := Vector2i.ZERO
var size := Vector2i.ZERO
var world_origin := Vector2.ZERO

var _margin := 0
var _solid := PackedByteArray()
var _edges: Dictionary[Vector2i, Array] = {}
var _texture: ImageTexture


static func from_layer(layer: TileMapLayer, margin: int) -> SolidGrid:
	var grid := SolidGrid.new()
	grid._margin = margin
	var used := layer.get_used_rect().grow(margin)
	grid.first_cell = used.position
	grid.size = used.size
	grid.world_origin = layer.to_global(layer.map_to_local(used.position)) - Vector2.ONE * TILE * 0.5
	grid._solid.resize(used.size.x * used.size.y)
	for cell in layer.get_used_cells():
		grid._solid[grid._index(cell)] = 255
	return grid


func is_solid(cell: Vector2i) -> bool:
	var local := cell - first_cell
	if local.x < 0 or local.y < 0 or local.x >= size.x or local.y >= size.y:
		return false
	return _solid[local.y * size.x + local.x] != 0


func has_cell(cell: Vector2i) -> bool:
	return Rect2i(first_cell, size).has_point(cell)


func cell_at(world: Vector2) -> Vector2i:
	return first_cell + Vector2i(((world - world_origin) / TILE).floor())


func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(world_origin + Vector2(cell - first_cell) * TILE, Vector2.ONE * TILE)


func cells() -> Rect2i:
	return Rect2i(first_cell, size)


func edge(away: Vector2i) -> Array[Vector2i]:
	if not _edges.has(away):
		var found: Array[Vector2i] = []
		var at := _solid.find(255)
		while at >= 0:
			if _solid[at + away.y * size.x] == 0:
				found.append(first_cell + Vector2i(at % size.x, floori(float(at) / size.x)))
			at = _solid.find(255, at + 1)
		_edges[away] = found
	return _edges[away]


func free_cells(from: Vector2i, step: Vector2i, limit: int) -> int:
	for d in limit + 1:
		if is_solid(from + step * d):
			return d
	return -1


func ceiling_over(point: Vector2, limit: float) -> float:
	var cell := cell_at(point)
	var step := Vector2i.DOWN if is_solid(cell) else Vector2i.UP
	for d in ceili(limit / TILE) + 1:
		if is_solid(cell) and not is_solid(cell + Vector2i.DOWN):
			return cell_rect(cell).end.y
		cell += step
	return INF


func floor_under(point: Vector2, limit: float) -> float:
	var cell := cell_at(point)
	var free := free_cells(cell, Vector2i.DOWN, ceili(limit / TILE))
	return INF if free < 0 else cell_rect(cell + Vector2i.DOWN * free).position.y


func to_texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(solid_image())
	return _texture


func to_texture_with(green: PackedByteArray, blue: PackedByteArray) -> ImageTexture:
	return ImageTexture.create_from_image(woven(solid_image(), to_image(green), to_image(blue)))


## three R8 pictures of one size as the channels of an RGB8 one
static func woven(red: Image, green: Image, blue: Image) -> Image:
	var width := red.get_width()
	var height := red.get_height()
	var rows := Image.create_empty(width * 3, height, false, Image.FORMAT_R8)
	var channels: Array[Image] = [red, green, blue]
	for channel in 3:
		for x in width:
			rows.blit_rect(channels[channel], Rect2i(x, 0, 1, height), Vector2i(x * 3 + channel, 0))
	return Image.create_from_data(width, height, false, Image.FORMAT_RGB8, rows.get_data())


func solid_image() -> Image:
	return to_image(_solid)


func to_image(bytes: PackedByteArray) -> Image:
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, bytes)


## 255 on and next to the cells that are `solid`, fading to 0 more than `reach` steps away, the bottom margin is no source
func fade_from(solid: bool, reach: int) -> PackedByteArray:
	var bytes := _sources(solid)
	var front := _rim(bytes)
	var count := bytes.size()
	var width := size.x
	for step in range(1, reach + 1):
		var value := roundi(clampf(1.0 - float(step - 1) / reach, 0.0, 1.0) * 255.0)
		var next := PackedInt32Array()
		for at in front:
			var column := at % width
			if column > 0 and bytes[at - 1] == 0:
				bytes[at - 1] = value
				next.append(at - 1)
			if column < width - 1 and bytes[at + 1] == 0:
				bytes[at + 1] = value
				next.append(at + 1)
			if at >= width and bytes[at - width] == 0:
				bytes[at - width] = value
				next.append(at - width)
			if at < count - width and bytes[at + width] == 0:
				bytes[at + width] = value
				next.append(at + width)
		front = next
	return bytes


func _sources(solid: bool) -> PackedByteArray:
	var rows := size.y - _margin
	var bytes := _solid.slice(0, rows * size.x)
	if not solid:
		bytes.fill(255)
		var at := _solid.find(255)
		while at >= 0 and at < bytes.size():
			bytes[at] = 0
			at = _solid.find(255, at + 1)
	var below := PackedByteArray()
	below.resize(_margin * size.x)
	below.fill(0)
	bytes.append_array(below)
	return bytes


func _rim(bytes: PackedByteArray) -> PackedInt32Array:
	var rim := PackedInt32Array()
	var width := size.x
	for y in size.y - _margin:
		var start := y * width
		var row := bytes.slice(start, start + width)
		var from := row.find(255)
		while from >= 0:
			var to := row.find(0, from)
			if to < 0:
				to = width
			if from > 0:
				rim.append(start + from)
			if to < width:
				rim.append(start + to - 1)
			for beside: int in [start - width, start + width]:
				if beside < 0 or beside >= bytes.size():
					continue
				var line := bytes.slice(beside, beside + width)
				var open := line.find(0, from)
				while open >= 0 and open < to:
					rim.append(start + open)
					open = line.find(0, open + 1)
			from = row.find(255, to)
	return rim


func _index(cell: Vector2i) -> int:
	var local := cell - first_cell
	return local.y * size.x + local.x
