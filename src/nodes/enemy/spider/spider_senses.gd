class_name SpiderSenses
extends RefCounted

const HAZARD_PROBE := 36.0
const HAZARD_MASK := 4
const SWEEP_STEP := 2.0
const OUTLINE: Array[Vector2] = [Vector2(5.5, 0.0), Vector2(0.0, -3.5), Vector2(-3.0, -6.0), Vector2(-16.0, -2.0), Vector2(-10.0, 2.5)]

var _spider: Spider
var _space_query := PhysicsShapeQueryParameters2D.new()
var _hit_shape := CircleShape2D.new()
var _reach_shape := CircleShape2D.new()
var _probe_query := PhysicsPointQueryParameters2D.new()


func _init(spider: Spider) -> void:
	_spider = spider
	_probe_query.collide_with_areas = true
	_probe_query.collide_with_bodies = false
	_probe_query.collision_mask = HAZARD_MASK
	_space_query.collision_mask = Spider.WORLD_MASK
	_hit_shape.radius = Spider.HIT_RADIUS
	_reach_shape.radius = SpiderLegs.UPPER + SpiderLegs.LOWER + 4.0


func find_player() -> Player:
	var player := GameManager.get_player()
	if player == null or not is_instance_valid(player) or player.is_dead or not player.is_inside_tree():
		return null
	return player


func hazard_ahead() -> bool:
	var surface := _spider.surface
	var u_probe := surface.wrap_u(_spider.body_u + _spider.direction * HAZARD_PROBE)
	var edge := surface.edge_at(u_probe)
	_probe_query.position = surface.point_at(u_probe, edge) + surface.normals[edge] * 4.0
	return not _space().intersect_point(_probe_query, 1).is_empty()


func line_clear(from: Vector2, to: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(from, to, Spider.WORLD_MASK)
	return _space().intersect_ray(ray).is_empty()


## How far below `from` the body can drop through the world, at most `most` px.
func reach_below(from: Vector2, most: float) -> float:
	return maxf(most * cast_fraction(from, Vector2(0.0, most)) - 0.5, 0.0)


## Whether the body can move straight from one surface place to another without hitting anything in the world on the way.
func path_clear(from: Vector2, to: Vector2) -> bool:
	var span := from.distance_to(to)
	return span >= 1.0 and cast_fraction(from, to - from) * span >= span - 1.0


func cast_fraction(from: Vector2, motion: Vector2) -> float:
	_space_query.shape = _hit_shape
	_space_query.transform = Transform2D(0.0, from)
	_space_query.motion = motion
	var fractions := _space().cast_motion(_space_query)
	_space_query.motion = Vector2.ZERO
	return fractions[0] if not fractions.is_empty() else 1.0


## How far the body hanging `hang_length` px below its anchor at `at` may swing, in radians, without touching the terrain.
func sway_room(at: Vector2, hang_length: float) -> float:
	var room := minf(0.08, 3.0 / hang_length)
	_space_query.shape = _hit_shape
	_space_query.transform = Transform2D(0.0, at)
	var space := _space()
	for side in [-1.0, 1.0]:
		_space_query.motion = Vector2(side * room * hang_length, 0.0)
		var fractions := space.cast_motion(_space_query)
		if not fractions.is_empty():
			room *= fractions[0]
	_space_query.motion = Vector2.ZERO
	return room


## Whether any terrain is within a leg's reach of `at`.
func near_tiles(at: Vector2) -> bool:
	_space_query.shape = _reach_shape
	_space_query.transform = Transform2D(0.0, at)
	return not _space().intersect_shape(_space_query, 1).is_empty()


## Px a body `half_width` px to each side of its centre line can travel from `from` along `way` before touching a tile, at most `most`.
func clear_run(from: Vector2, way: Vector2, most: float, half_width := Spider.HIT_RADIUS - 0.5) -> float:
	var surface := _spider.surface
	var across := way.orthogonal() * half_width
	var travelled := 0.0
	while travelled < most:
		var point := from + way * travelled
		if surface.is_solid(point) or surface.is_solid(point + across) or surface.is_solid(point - across):
			var low := maxf(travelled - SWEEP_STEP, 0.0)
			var high := travelled
			for n in 5:
				var middle := (low + high) * 0.5
				var probe := from + way * middle
				if surface.is_solid(probe) or surface.is_solid(probe + across) or surface.is_solid(probe - across):
					high = middle
				else:
					low = middle
			return low
		travelled += SWEEP_STEP
	return most


## Whether the drawn body at `hub` turned by `angle` keeps out of the tiles.
func body_clear(hub: Vector2, angle: float, face: float) -> bool:
	var surface := _spider.surface
	var xf := Transform2D(angle, Vector2(face, 1.0), 0.0, hub)
	for point in OUTLINE:
		if surface.is_solid(xf * point):
			return false
	var center := xf * Spider.HIT_CENTER
	for k in 8:
		if surface.is_solid(center + Vector2.from_angle(k * TAU / 8.0) * (Spider.HIT_RADIUS - 1.0)):
			return false
	return true


func touches(player: Player, center: Vector2) -> bool:
	if center.distance_squared_to(player.global_position) > 60.0 * 60.0:
		return false
	var shape_node := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return false
	var half: Vector2 = (shape_node.shape as RectangleShape2D).size * 0.5
	var local := shape_node.global_transform.affine_inverse() * center
	return local.clamp(-half, half).distance_to(local) <= Spider.HIT_RADIUS


func _space() -> PhysicsDirectSpaceState2D:
	return _spider.get_world_2d().direct_space_state
