class_name LevelGround
extends RefCounted
## The tiles of one layer in world cells. Old tiles keep their picture and their order, only where the rock around them changes they get a new one.

const TILE := LevelCells.TILE
const RECORD := 12
const AROUND: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]

## cell to the 8 bytes that name its picture
var tiles := {}
## cells from the last look at the pictures, what differs from it needs a new one
var before := {}
## what the layer stands off the grid of the world
var slack := Vector2.ZERO
var errors: PackedStringArray = []

var _tile_set: TileSet
var _offset := Vector2i.ZERO
var _head: PackedByteArray


static func read(layer: TileMapLayer) -> LevelGround:
	var ground := LevelGround.new()
	var world := LevelThings.world_of(layer)
	if not world.x.is_equal_approx(Vector2.RIGHT) or not world.y.is_equal_approx(Vector2.DOWN):
		ground.errors.append("layer %s is turned or scaled" % layer.name)
	ground._offset = Vector2i((world.origin / TILE).round())
	ground.slack = world.origin - Vector2(ground._offset * TILE)
	ground._tile_set = layer.tile_set
	var data := layer.tile_map_data
	ground._head = data.slice(0, 2)
	for at in range(2, data.size(), RECORD):
		ground.tiles[Vector2i(data.decode_s16(at), data.decode_s16(at + 2)) + ground._offset] = data.slice(at + 4, at + RECORD)
	ground.before = ground.tiles.duplicate()
	return ground


func data() -> PackedByteArray:
	var bytes := _head.duplicate()
	for cell: Vector2i in tiles:
		var at := bytes.size()
		bytes.resize(at + 4)
		bytes.encode_s16(at, cell.x - _offset.x)
		bytes.encode_s16(at + 2, cell.y - _offset.y)
		bytes.append_array(tiles[cell])
	return bytes


func shift(by: LevelShift) -> void:
	tiles = _moved(tiles, by, true)
	before = _moved(before, by, false)
	put(by.filled(tiles))


func put(cells: Array[Vector2i]) -> void:
	for cell in cells:
		if not tiles.has(cell):
			tiles[cell] = PackedByteArray()


func cut(cells: Array[Vector2i]) -> void:
	for cell in cells:
		tiles.erase(cell)


## gives new rock its pictures and old rock with a new neighbour or one less, returns the old ones among them
func join() -> Array[Vector2i]:
	var joined := {}
	for cell: Vector2i in tiles:
		if not before.has(cell):
			joined[cell] = true
	var old: Array[Vector2i] = []
	for cell: Vector2i in tiles:
		if before.has(cell) and _is_rock(tiles[cell]) and AROUND.any(func(side: Vector2i) -> bool: return tiles.has(cell + side) != before.has(cell + side)):
			joined[cell] = true
			old.append(cell)
	if joined.is_empty():
		return old
	_paint(joined)
	before = tiles.duplicate()
	return old


func _paint(joined: Dictionary) -> void:
	var window := {}
	for cell: Vector2i in joined:
		for y in range(-2, 3):
			for x in range(-2, 3):
				if tiles.has(cell + Vector2i(x, y)):
					window[cell + Vector2i(x, y)] = true
	var cells: Array[Vector2i] = []
	cells.assign(window.keys())
	cells.sort()
	var scratch := TileMapLayer.new()
	scratch.tile_set = _tile_set
	seed(1)
	scratch.set_cells_terrain_connect(cells, 0, 0)
	for cell: Vector2i in joined:
		var picture := PackedByteArray()
		picture.resize(8)
		picture.encode_u16(0, scratch.get_cell_source_id(cell))
		picture.encode_u16(2, scratch.get_cell_atlas_coords(cell).x)
		picture.encode_u16(4, scratch.get_cell_atlas_coords(cell).y)
		picture.encode_u16(6, scratch.get_cell_alternative_tile(cell))
		tiles[cell] = picture
	scratch.free()


func _moved(from: Dictionary, by: LevelShift, tell: bool) -> Dictionary:
	var to := {}
	var lost := 0
	for cell: Vector2i in from:
		lost += int(to.has(by.cell(cell)))
		to[by.cell(cell)] = from[cell]
	if lost > 0 and tell:
		errors.append("the shift by %s puts %d tiles on top of others" % [by.by, lost])
	return to


func _is_rock(picture: PackedByteArray) -> bool:
	var source := _tile_set.get_source(picture.decode_u16(0)) as TileSetAtlasSource
	if source == null:
		return false
	var tile := source.get_tile_data(Vector2i(picture.decode_u16(2), picture.decode_u16(4)), picture.decode_u16(6))
	return tile != null and tile.terrain_set == 0 and tile.terrain == 0
