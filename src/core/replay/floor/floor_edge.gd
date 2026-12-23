class_name FloorEdge
extends RefCounted
## the upper edge of what he stands on

## tiles are only recorded in here, the others are always where they were
const MOVED_TILES := &"moved_tiles"
const REACH := Vector2(0.0, 5.0)
## px his feet may be off it, and lower than the ends of one that hangs
const LOOSE := 5.0
const GIVES := 30.0
## how far up the normal of a floor points at least
const UP := 0.6
## edges of a polygon that turn less are one floor
const BENT := 0.2
const MOST_CELLS := 24
const INTO := 2.0
## a box may turn over, its upper edge is looked for each time
const ANY := -1

var body: Node2D
var shape: Node2D
var hung: HungFloor
var left := Vector2.ZERO
var right := Vector2.ZERO

var _cell := Vector2i.ZERO
var _first_edge := ANY


## null on ground that never changes and on what a recording draws anyway
static func under(player: Player, feet: Vector2) -> FloorEdge:
	var hit := player.move_and_collide(REACH, true)
	if hit == null or hit.get_normal().y > -UP:
		return null
	var edge := FloorEdge.new()
	edge.body = hit.get_collider() as Node2D
	if edge.body is TileMapLayer:
		var tiles := edge.body as TileMapLayer
		if not tiles.is_in_group(MOVED_TILES):
			return null
		edge._cell = tiles.local_to_map(tiles.to_local(hit.get_position() - hit.get_normal() * INTO))
	else:
		edge.shape = hit.get_collider_shape() as Node2D
		if edge.shape == null or _is_drawn(edge.body):
			return null
		edge.hung = HungFloor.of(edge.body)
		var outline := edge._outline()
		edge._first_edge = _nearest_edge(outline, feet) if outline.size() != 4 else ANY
	return edge if edge.read(player.collision_mask) else null


## false once it carries nobody
func read(mask: int) -> bool:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return false
	if body is TileMapLayer:
		return _read_tiles(body as TileMapLayer)
	if not is_instance_valid(shape) or shape.get(&"disabled") or (body as CollisionObject2D).collision_layer & mask == 0:
		return false
	if hung != null:
		_lay(hung.left(), hung.right())
	else:
		_read_outline()
	return true


func holds(feet: Vector2) -> bool:
	if feet.x < left.x - LOOSE * 2.0 or feet.x > right.x + LOOSE * 2.0:
		return false
	var share := clampf((feet.x - left.x) / maxf(right.x - left.x, 1.0), 0.0, 1.0)
	var under_it := feet.y - lerpf(left.y, right.y, share)
	return under_it > -LOOSE and under_it < (GIVES if hung != null else LOOSE)


func is_same(other: FloorEdge) -> bool:
	if left.distance_to(other.left) < LOOSE and right.distance_to(other.right) < LOOSE:
		return true
	return body == other.body and (hung != null or shape != null and shape == other.shape and _first_edge == other._first_edge)


static func _is_drawn(by: Node2D) -> bool:
	for track: ReplayTrack in by.get_tree().get_nodes_in_group(ReplayTrack.GROUP):
		var target := track.target()
		if (target == by or target.is_ancestor_of(by)) and track.shows_floor() and not track.is_rooted() and not String(target.get_path()).contains("@"):
			return true
	return false


func _lay(a: Vector2, b: Vector2) -> void:
	left = a if a.x <= b.x else b
	right = b if a.x <= b.x else a


func _outline() -> PackedVector2Array:
	if shape is CollisionPolygon2D:
		return shape.global_transform * (shape as CollisionPolygon2D).polygon
	var form := (shape as CollisionShape2D).shape
	if form is ConvexPolygonShape2D:
		return shape.global_transform * (form as ConvexPolygonShape2D).points
	var box := form.get_rect()
	if form is CircleShape2D:
		box = Rect2(box.position.x * 0.7, box.position.y, box.size.x * 0.7, box.size.y)
		return Transform2D(0.0, shape.global_position) * _corners(box)
	return shape.global_transform * _corners(box)


static func _corners(box: Rect2) -> PackedVector2Array:
	return [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]


func _read_outline() -> void:
	var points := _outline()
	var from := _first_edge
	if from == ANY:
		from = _highest_edge(points)
	var to := from
	var way := _way(points, from)
	for i in points.size():
		if absf(angle_difference(_way(points, from - 1), way)) > BENT:
			break
		from -= 1
	for i in points.size():
		if absf(angle_difference(_way(points, to + 1), way)) > BENT:
			break
		to += 1
	_lay(points[posmod(from, points.size())], points[posmod(to + 1, points.size())])


static func _way(points: PackedVector2Array, edge: int) -> float:
	return (points[posmod(edge + 1, points.size())] - points[posmod(edge, points.size())]).angle()


# how much an edge looks up, outlines go round either way
static func _faces_up(points: PackedVector2Array, edge: int) -> float:
	var along := Vector2.from_angle(_way(points, edge)).x
	return along if not Geometry2D.is_polygon_clockwise(points) else -along


static func _highest_edge(points: PackedVector2Array) -> int:
	var best := 0
	for i in range(1, points.size()):
		if _faces_up(points, i) > _faces_up(points, best):
			best = i
	return best


static func _nearest_edge(points: PackedVector2Array, feet: Vector2) -> int:
	var best := _highest_edge(points)
	var nearest := INF
	for i in points.size():
		if _faces_up(points, i) < UP:
			continue
		var away := feet.distance_to(Geometry2D.get_closest_point_to_segment(feet, points[i], points[(i + 1) % points.size()]))
		if away < nearest:
			nearest = away
			best = i
	return best


func _read_tiles(tiles: TileMapLayer) -> bool:
	if not tiles.enabled or not tiles.collision_enabled or tiles.get_cell_source_id(_cell) < 0:
		return false
	# the layer may lie on its side or on its head
	var up := Vector2i(tiles.global_transform.affine_inverse().basis_xform(Vector2.UP).normalized().round())
	var along := Vector2i(-up.y, up.x)
	var from := _cell
	var to := _cell
	for i in MOST_CELLS:
		if not _is_top(tiles, from - along, up):
			break
		from -= along
	for i in MOST_CELLS:
		if not _is_top(tiles, to + along, up):
			break
		to += along
	var half := Vector2(tiles.tile_set.tile_size) * 0.5
	_lay(tiles.to_global(tiles.map_to_local(from) + Vector2(up - along) * half), tiles.to_global(tiles.map_to_local(to) + Vector2(up + along) * half))
	return true


static func _is_top(tiles: TileMapLayer, cell: Vector2i, up: Vector2i) -> bool:
	return tiles.get_cell_source_id(cell) >= 0 and tiles.get_cell_source_id(cell + up) < 0
