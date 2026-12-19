class_name TilePlatformBuilder
extends RefCounted

const TILE_SOURCE_ID: int = 1
const SINGLE: Vector2i = Vector2i(3, 0)
const LEFT: Vector2i = Vector2i(0, 0)
const MIDDLE: Vector2i = Vector2i(1, 0)
const RIGHT: Vector2i = Vector2i(2, 0)


static func atlas_coords(index: int, length: int) -> Vector2i:
	if length == 1:
		return SINGLE
	if index == 0:
		return LEFT
	if index == length - 1:
		return RIGHT
	return MIDDLE


static func build(layer: TileMapLayer, length: int) -> void:
	for i in length:
		layer.set_cell(Vector2i(i, 0), TILE_SOURCE_ID, atlas_coords(i, length))
