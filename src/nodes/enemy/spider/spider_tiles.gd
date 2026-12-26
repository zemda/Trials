class_name SpiderTiles
extends RefCounted
## edges are kept in quarter px so that shared ones match exactly

const Q := 4.0
const NO_EDGE := Vector4i.ZERO
const EMPTY := 0
const FULL := 1
const PARTIAL := 2

# all spiders of a level look for their map in the same tick
static var _layers: Array[Node] = []

var _map: TileMapLayer
var _edge_cache := {}
var _shape_cache := {}
var _cell_kinds := {}
var _read: Dictionary[Vector2i, TileData] = {}
var _tile := Vector2.ONE
var _from_global := Transform2D.IDENTITY


func _use_map(map: TileMapLayer) -> void:
	_map = map
	_from_global = map.global_transform.affine_inverse()
	_tile = Vector2(map.tile_set.tile_size)


static func find_tile_map(from: Node2D, preferred: TileMapLayer = null) -> TileMapLayer:
	if preferred != null and is_instance_valid(preferred):
		return preferred
	if _layers.is_empty():
		_layers = from.get_tree().root.find_children("*", "TileMapLayer", true, false)
		_forget_layers.call_deferred()
	var ancestor := from.get_parent()
	while ancestor != null:
		var best := _closest_layer(_layers.filter(ancestor.is_ancestor_of), from)
		if best != null:
			return best
		ancestor = ancestor.get_parent()
	for manager in from.get_tree().get_nodes_in_group(PathfinderManager.GROUP):
		var layer = manager.get("tile_map")
		if layer is TileMapLayer:
			return layer
	return null


static func _forget_layers() -> void:
	_layers = []


static func _closest_layer(layers: Array, from: Node2D) -> TileMapLayer:
	var best: TileMapLayer = null
	var best_distance := INF
	for node in layers:
		var layer := node as TileMapLayer
		if not layer.collision_enabled or layer.tile_set == null or layer.tile_set.get_physics_layers_count() == 0:
			continue
		if layer.get_world_2d() != from.get_world_2d():
			continue
		var cell := layer.local_to_map(layer.to_local(from.global_position))
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if layer.get_cell_source_id(cell + Vector2i(dx, dy)) != -1:
					var distance := Vector2(dx, dy).length()
					if distance < best_distance:
						best_distance = distance
						best = layer
	return best


func _is_map_unchanged() -> bool:
	for cell in _read:
		if _map.get_cell_tile_data(cell) != _read[cell]:
			return false
	return _from_global == _map.global_transform.affine_inverse()


# a kept surface must not answer with what its last life saw
func forget_asked() -> void:
	_cell_kinds.clear()
	for cell: Vector2i in _shape_cache.keys():
		if not _edge_cache.has(cell):
			_shape_cache.erase(cell)
			_read.erase(cell)


func _to_px(q: Vector2i) -> Vector2:
	return Vector2(q) / Q


func _nearest_edge(near: Vector2, snap_distance: float) -> Vector4i:
	var tile := Vector2(_map.tile_set.tile_size)
	var center := _map.local_to_map(near)
	var radius := ceili(snap_distance / minf(tile.x, tile.y)) + 1
	var best := NO_EDGE
	var best_distance := snap_distance
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cell := center + Vector2i(dx, dy)
			for edge in _edges_of(cell):
				if not _is_boundary(edge, cell):
					continue
				var a := _to_px(Vector2i(edge.x, edge.y))
				var b := _to_px(Vector2i(edge.z, edge.w))
				var d := (b - a).normalized()
				if (near - a).dot(Vector2(d.y, -d.x)) < -2.0:
					continue
				var distance := Geometry2D.get_closest_point_to_segment(near, a, b).distance_to(near)
				if distance < best_distance - 0.001:
					best_distance = distance
					best = edge
	return best


func _next_edge(edge: Vector4i) -> Vector4i:
	var vertex := Vector2i(edge.z, edge.w)
	var incoming := Vector2(edge.z - edge.x, edge.w - edge.y).normalized()
	var best := NO_EDGE
	var best_turn := -INF
	for cell in _cells_at(vertex):
		for candidate in _edges_of(cell):
			if candidate.x != vertex.x or candidate.y != vertex.y or not _is_boundary(candidate, cell):
				continue
			var outgoing := Vector2(candidate.z - candidate.x, candidate.w - candidate.y).normalized()
			var turn := atan2(incoming.cross(outgoing), incoming.dot(outgoing))
			if absf(absf(turn) - PI) > 0.0001 and turn > best_turn:
				best_turn = turn
				best = candidate
	return best


func _previous_edge(edge: Vector4i) -> Vector4i:
	var vertex := Vector2i(edge.x, edge.y)
	var outgoing := Vector2(edge.z - edge.x, edge.w - edge.y).normalized()
	var best := NO_EDGE
	var best_turn := -INF
	for cell in _cells_at(vertex):
		for candidate in _edges_of(cell):
			if candidate.z != vertex.x or candidate.w != vertex.y or not _is_boundary(candidate, cell):
				continue
			var incoming := Vector2(candidate.z - candidate.x, candidate.w - candidate.y).normalized()
			var turn := atan2(incoming.cross(outgoing), incoming.dot(outgoing))
			if absf(absf(turn) - PI) > 0.0001 and turn > best_turn:
				best_turn = turn
				best = candidate
	return best


func _edge_length(edge: Vector4i) -> float:
	return _map.global_transform.basis_xform(_to_px(Vector2i(edge.z, edge.w)) - _to_px(Vector2i(edge.x, edge.y))).length()


func is_solid(point: Vector2) -> bool:
	var local := _from_global * point
	var cell := Vector2i(floori(local.x / _tile.x), floori(local.y / _tile.y))
	var kind: int = _cell_kinds.get(cell, -1)
	if kind == -1:
		kind = _cell_kind(cell)
		_cell_kinds[cell] = kind
	if kind != PARTIAL:
		return kind == FULL
	for shape in _shapes_of(cell):
		if Geometry2D.is_point_in_polygon(local, shape):
			return true
	return false


func _cells_at(vertex: Vector2i) -> Array[Vector2i]:
	var at := _to_px(vertex)
	var cells: Array[Vector2i] = []
	for offset in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		var cell := _map.local_to_map(at + offset)
		if not cells.has(cell):
			cells.append(cell)
	return cells


func _edges_of(cell: Vector2i) -> Array:
	if _edge_cache.has(cell):
		return _edge_cache[cell]
	var edges := []
	for shape in _shapes_of(cell):
		for i in shape.size():
			var a := _to_q(shape[i])
			var b := _to_q(shape[(i + 1) % shape.size()])
			if a != b:
				edges.append(Vector4i(a.x, a.y, b.x, b.y))
	_edge_cache[cell] = edges
	return edges


func _shapes_of(cell: Vector2i) -> Array:
	if _shape_cache.has(cell):
		return _shape_cache[cell]
	var shapes := []
	var data := _map.get_cell_tile_data(cell)
	_read[cell] = data
	if data != null:
		var center := _map.map_to_local(cell)
		for polygon in data.get_collision_polygons_count(0):
			var source := data.get_collision_polygon_points(0, polygon)
			if source.size() < 3:
				continue
			var shape := PackedVector2Array()
			for point in source:
				if data.transpose:
					point = Vector2(point.y, point.x)
				if data.flip_h:
					point.x = -point.x
				if data.flip_v:
					point.y = -point.y
				shape.append(center + point)
			var area := 0.0
			for i in shape.size():
				area += shape[i].cross(shape[(i + 1) % shape.size()])
			if area < 0.0:
				shape.reverse()
			shapes.append(shape)
	_shape_cache[cell] = shapes
	return shapes


func _cell_kind(cell: Vector2i) -> int:
	var shapes := _shapes_of(cell)
	if shapes.is_empty():
		return EMPTY
	var area := 0.0
	for shape in shapes:
		for i in shape.size():
			area += shape[i].cross(shape[(i + 1) % shape.size()]) * 0.5
	return FULL if shapes.size() == 1 and absf(absf(area) - _tile.x * _tile.y) < 0.01 else PARTIAL


func _is_boundary(edge: Vector4i, cell: Vector2i) -> bool:
	var a := _to_px(Vector2i(edge.x, edge.y))
	var b := _to_px(Vector2i(edge.z, edge.w))
	var d := (b - a).normalized()
	var neighbour := _map.local_to_map((a + b) * 0.5 + Vector2(d.y, -d.x) * 0.5)
	if neighbour == cell:
		return true
	return not _edges_of(neighbour).has(Vector4i(edge.z, edge.w, edge.x, edge.y))


func _to_q(local: Vector2) -> Vector2i:
	return Vector2i(roundi(local.x * Q), roundi(local.y * Q))
