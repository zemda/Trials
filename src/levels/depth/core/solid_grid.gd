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


## the solid cells with none above them or none below, row by row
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


## free cells from one on before the next solid one, -1 when there is none within limit
func free_cells(from: Vector2i, step: Vector2i, limit: int) -> int:
	for d in limit + 1:
		if is_solid(from + step * d):
			return d
	return -1


## height of the underside above a point, or of the rock the point is in, INF when there is none within limit
func ceiling_over(point: Vector2, limit: float) -> float:
	var cell := cell_at(point)
	var step := Vector2i.DOWN if is_solid(cell) else Vector2i.UP
	for d in ceili(limit / TILE) + 1:
		if is_solid(cell) and not is_solid(cell + Vector2i.DOWN):
			return cell_rect(cell).end.y
		cell += step
	return INF


## height of the ground under a point, INF when there is none within limit
func floor_under(point: Vector2, limit: float) -> float:
	var cell := cell_at(point)
	var free := free_cells(cell, Vector2i.DOWN, ceili(limit / TILE))
	return INF if free < 0 else cell_rect(cell + Vector2i.DOWN * free).position.y


func to_texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(to_image(_solid))
	return _texture


## red are the solid cells, green and blue two more things to know of every cell
func to_texture_with(green: PackedByteArray, blue: PackedByteArray) -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(_solid.size() * 3)
	for i in _solid.size():
		bytes[3 * i] = _solid[i]
		bytes[3 * i + 1] = green[i]
		bytes[3 * i + 2] = blue[i]
	return ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, bytes))


func to_image(bytes: PackedByteArray) -> Image:
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, bytes)


## steps to the nearest solid (or open) cell, capped at limit, the ground goes on below its lowest row
func steps_from(solid: bool, limit: int) -> PackedInt32Array:
	var count := size.x * size.y
	var steps := PackedInt32Array()
	steps.resize(count)
	steps.fill(limit)
	var queue := PackedInt32Array()
	for i in count - size.x * _margin:
		if (_solid[i] != 0) == solid:
			steps[i] = 0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		var next := steps[at] + 1
		if next >= limit:
			continue
		var column := at % size.x
		var around: Array[int] = []
		if column > 0:
			around.append(at - 1)
		if column < size.x - 1:
			around.append(at + 1)
		if at >= size.x:
			around.append(at - size.x)
		if at < count - size.x:
			around.append(at + size.x)
		for to in around:
			if steps[to] > next:
				steps[to] = next
				queue.append(to)
	return steps


## 255 next to the seed cells, fading to 0 over reach steps
func fade_bytes(steps: PackedInt32Array, reach: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(steps.size())
	for i in steps.size():
		bytes[i] = roundi(clampf(1.0 - float(steps[i] - 1) / reach, 0.0, 1.0) * 255.0)
	return bytes


func _index(cell: Vector2i) -> int:
	var local := cell - first_cell
	return local.y * size.x + local.x
