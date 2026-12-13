class_name TileCorners
## Finds the convex tile corner a straight line bends around; shared by the grappling hook and held ropes.

const MAX_EDGE_WALK := 64
const PARTIAL_PENALTY := 100000.0
const CORNER_PUSH := 1.5
const MIN_WRAP_DISTANCE := 1.0


static func cast(space: PhysicsDirectSpaceState2D, mask: int, from: Vector2, to: Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, mask))


static func segment_blocked(space: PhysicsDirectSpaceState2D, mask: int, from: Vector2, to: Vector2) -> bool:
	var hit := cast(space, mask, from, to)
	if hit.is_empty():
		return false
	return (hit.position as Vector2).distance_to(to) >= MIN_WRAP_DISTANCE and (hit.position as Vector2).distance_to(from) >= MIN_WRAP_DISTANCE


static func find(space: PhysicsDirectSpaceState2D, mask: int, layer: TileMapLayer, hit: Dictionary, from: Vector2, to: Vector2) -> Dictionary:
	var hit_point: Vector2 = hit.position
	var normal: Vector2 = hit.normal
	var cell := layer.local_to_map(layer.to_local(hit_point - normal))
	if layer.get_cell_source_id(cell) == -1:
		return {}

	var candidates := {}
	for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var vertex: Vector2i = cell + corner
		_collect_corners(layer, vertex, candidates)

	var best := {}
	var best_score := INF
	for vertex in candidates:
		var corner_pos := _vertex_position(layer, vertex, candidates[vertex])
		if corner_pos.distance_to(from) < 1.0 or corner_pos.distance_to(to) < 1.0:
			continue
		if segment_blocked(space, mask, from, corner_pos):
			continue
		var score := from.distance_to(corner_pos) + corner_pos.distance_to(to)
		if segment_blocked(space, mask, corner_pos, to):
			score += PARTIAL_PENALTY
		if score < best_score:
			best_score = score
			best = {"position": corner_pos}
	return best


static func is_solid_near(layer: TileMapLayer, point: Vector2, reach: float) -> bool:
	for offset in [Vector2(-reach, -reach), Vector2(reach, -reach), Vector2(-reach, reach), Vector2(reach, reach)]:
		if _is_solid(layer, layer.local_to_map(layer.to_local(point + offset))):
			return true
	return false


static func _collect_corners(layer: TileMapLayer, vertex: Vector2i, candidates: Dictionary) -> void:
	var solid_count := _solid_around(layer, vertex)
	if solid_count == 1:
		candidates[vertex] = _outward_direction(layer, vertex)
		return
	if solid_count != 2:
		return
	var axis := _face_axis(layer, vertex)
	if axis == Vector2i.ZERO:
		return
	for direction in [axis, -axis]:
		var walker: Vector2i = vertex
		for step in MAX_EDGE_WALK:
			walker += direction
			var count := _solid_around(layer, walker)
			if count == 1:
				candidates[walker] = _outward_direction(layer, walker)
				break
			if count != 2 or _face_axis(layer, walker) != axis:
				break


static func _is_solid(layer: TileMapLayer, cell: Vector2i) -> bool:
	return layer.get_cell_source_id(cell) != -1


static func _solid_around(layer: TileMapLayer, vertex: Vector2i) -> int:
	var count := 0
	for offset in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if _is_solid(layer, vertex + offset):
			count += 1
	return count


static func _face_axis(layer: TileMapLayer, vertex: Vector2i) -> Vector2i:
	var top_left := _is_solid(layer, vertex + Vector2i(-1, -1))
	var top_right := _is_solid(layer, vertex + Vector2i(0, -1))
	var bottom_left := _is_solid(layer, vertex + Vector2i(-1, 0))
	var bottom_right := _is_solid(layer, vertex)
	if top_left == top_right and bottom_left == bottom_right:
		return Vector2i(1, 0)
	if top_left == bottom_left and top_right == bottom_right:
		return Vector2i(0, 1)
	return Vector2i.ZERO


static func _outward_direction(layer: TileMapLayer, vertex: Vector2i) -> Vector2i:
	for offset in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if _is_solid(layer, vertex + offset):
			return -offset * 2 - Vector2i(1, 1)
	return Vector2i.ZERO


static func _vertex_position(layer: TileMapLayer, vertex: Vector2i, outward: Vector2i) -> Vector2:
	var half := Vector2(layer.tile_set.tile_size) * 0.5
	var local := layer.map_to_local(vertex) - half
	var push := Vector2(outward).normalized() * CORNER_PUSH
	return layer.to_global(local) + layer.global_transform.basis_xform(push)
