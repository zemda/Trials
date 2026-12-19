class_name TileSnapshot
extends RefCounted

enum Kind { EMPTY, SOLID, SLOPE_UP_RIGHT, SLOPE_UP_LEFT, PARTIAL }

const MARGIN := 12

var origin := Vector2i.ZERO
var width := 0
var height := 0
var cell_size := Vector2(16.0, 16.0)
var kinds := PackedByteArray()


static func from_tile_map(tile_map: TileMapLayer) -> TileSnapshot:
	var snapshot := TileSnapshot.new()
	if tile_map.tile_set != null:
		snapshot.cell_size = Vector2(tile_map.tile_set.tile_size)
	var used := tile_map.get_used_rect()
	snapshot.origin = used.position - Vector2i(MARGIN, MARGIN)
	snapshot.width = used.size.x + MARGIN * 2
	snapshot.height = used.size.y + MARGIN * 2
	snapshot.kinds.resize(snapshot.width * snapshot.height)
	if not tile_map.collision_enabled:
		return snapshot

	for cell in tile_map.get_used_cells():
		var data := tile_map.get_cell_tile_data(cell)
		if data == null:
			continue
		var kind := _classify(data, tile_map.get_cell_alternative_tile(cell), snapshot.cell_size)
		if kind != Kind.EMPTY:
			snapshot.kinds[snapshot.index(cell)] = kind
	return snapshot


func duplicate_snapshot() -> TileSnapshot:
	var copy := TileSnapshot.new()
	copy.origin = origin
	copy.width = width
	copy.height = height
	copy.cell_size = cell_size
	copy.kinds = kinds.duplicate()
	return copy


func index(cell: Vector2i) -> int:
	return (cell.y - origin.y) * width + (cell.x - origin.x)


func contains(cell: Vector2i) -> bool:
	return cell.x >= origin.x and cell.y >= origin.y and cell.x < origin.x + width and cell.y < origin.y + height


func kind_at(cell: Vector2i) -> int:
	if not contains(cell):
		return Kind.EMPTY
	return kinds[index(cell)]


func is_blocked(cell: Vector2i) -> bool:
	return kind_at(cell) != Kind.EMPTY


static func _classify(data: TileData, alternative: int, size: Vector2) -> int:
	if data.get_collision_polygons_count(0) == 0:
		return Kind.EMPTY
	if data.get_collision_polygons_count(0) > 1:
		return Kind.PARTIAL
	var transpose := (alternative & TileSetAtlasSource.TRANSFORM_TRANSPOSE) != 0
	var flip := Vector2i(-1 if (alternative & TileSetAtlasSource.TRANSFORM_FLIP_H) != 0 else 1,
			-1 if (alternative & TileSetAtlasSource.TRANSFORM_FLIP_V) != 0 else 1)
	var points := data.get_collision_polygon_points(0, 0)
	var half := size * 0.5
	var corners: Dictionary[Vector2i, bool] = {}
	for point in points:
		var corner := Vector2i(roundi(point.x / half.x), roundi(point.y / half.y))
		if not point.is_equal_approx(Vector2(corner) * half) or absi(corner.x) != 1 or absi(corner.y) != 1:
			return Kind.PARTIAL
		if transpose:
			corner = Vector2i(corner.y, corner.x)
		corners[corner * flip] = true
	if corners.size() == 4:
		return Kind.SOLID
	if corners.size() != 3:
		return Kind.PARTIAL
	var bottom_left := corners.has(Vector2i(-1, 1))
	var bottom_right := corners.has(Vector2i(1, 1))
	if bottom_left and bottom_right:
		if corners.has(Vector2i(1, -1)):
			return Kind.SLOPE_UP_RIGHT
		if corners.has(Vector2i(-1, -1)):
			return Kind.SLOPE_UP_LEFT
	return Kind.PARTIAL
