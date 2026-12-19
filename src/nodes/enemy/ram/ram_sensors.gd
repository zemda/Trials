class_name RamSensors
extends RefCounted

const WORLD_MASK := 1
const HAZARD_MASK := 4
const HAZARD_ABOVE := 24.0
const LANE_HEIGHT := 8.0
const SIGHT_EYE := Vector2(0.0, -30.0)
const PLAYER_CHEST := Vector2(0.0, -14.0)

var _ram: Ram
var _ray := PhysicsRayQueryParameters2D.new()
var _sight := PhysicsRayQueryParameters2D.new()
var _hazard_query := PhysicsShapeQueryParameters2D.new()


func _init(ram: Ram) -> void:
	_ram = ram
	_ray.collision_mask = WORLD_MASK
	_ray.hit_from_inside = true
	_sight.collision_mask = WORLD_MASK
	_sight.hit_from_inside = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(Ram.HALF_WIDTH * 2.0 - 4.0, Ram.BACK_HEIGHT + HAZARD_ABOVE - 2.0)
	_hazard_query.shape = shape
	_hazard_query.collision_mask = HAZARD_MASK
	_hazard_query.collide_with_areas = true
	_hazard_query.collide_with_bodies = false


func sees(player: Player) -> bool:
	if player == null:
		return false
	var position := _ram.global_position
	if absf(player.global_position.y + Ram.PLAYER_FEET - position.y) > _ram.level_band:
		return false
	var dx := player.global_position.x - position.x
	if absf(dx) > _ram.sight_range:
		return false
	if not _ram.sees_behind and dx * _ram.facing < 0.0:
		return false
	if _ram.one_way and dx * _ram.start_facing < 0.0:
		return false
	_sight.exclude = SwitchTarget.see_through_bodies(_ram.get_tree())
	if _blocked(_sight, position + SIGHT_EYE, player.global_position + PLAYER_CHEST):
		return false
	if absf(dx) <= Ram.HALF_WIDTH:
		return true
	var lane_y := position.y - LANE_HEIGHT
	var start := Vector2(position.x + signf(dx) * (Ram.HALF_WIDTH - 1.0), lane_y)
	return not _blocked(_sight, start, Vector2(player.global_position.x, lane_y))


func floor_at(x: float) -> bool:
	var y := _ram.global_position.y
	return _blocked(_ray, Vector2(x, y - 4.0), Vector2(x, y + Ram.EDGE_DEPTH))


func ledge_stop(direction: int, reach: float) -> float:
	var front := _ram.global_position.x + direction * Ram.HALF_WIDTH
	var lane_y := _ram.global_position.y - LANE_HEIGHT
	_ray.from = Vector2(front - direction, lane_y)
	_ray.to = Vector2(front + direction * reach, lane_y)
	var wall := _ram.get_world_2d().direct_space_state.intersect_ray(_ray)
	if not wall.is_empty():
		reach = maxf(absf(wall["position"].x - front) - 1.0, 0.0)
	if floor_at(front + direction * reach):
		return INF
	var near := 0.0
	var far := 0.0 if not floor_at(front) else reach
	for _step in 6:
		var mid := (near + far) * 0.5
		if floor_at(front + direction * mid):
			near = mid
		else:
			far = mid
	return front + direction * (near + Ram.EDGE_OVERHANG) - direction * Ram.HALF_WIDTH


func wall_ahead(direction: int) -> bool:
	for i in _ram.get_slide_collision_count():
		var collision := _ram.get_slide_collision(i)
		if collision.get_angle(_ram.up_direction) > _ram.floor_max_angle + 0.01 and collision.get_normal().x * direction < -0.3:
			return true
	return false


func hazard_kills() -> bool:
	_hazard_query.transform = Transform2D(0.0, _ram.global_position + Vector2(0.0, -(Ram.BACK_HEIGHT + HAZARD_ABOVE) * 0.5 - 1.0))
	for hit in _ram.get_world_2d().direct_space_state.intersect_shape(_hazard_query, 8):
		var trap := _trap_of(hit["collider"] as Node)
		if trap != null and trap.active and trap.is_deadly_to_enemies():
			return true
	return false


func _trap_of(node: Node) -> Trap:
	while node != null:
		if node is Trap:
			return node
		node = node.get_parent()
	return null


func _blocked(query: PhysicsRayQueryParameters2D, from: Vector2, to: Vector2) -> bool:
	query.from = from
	query.to = to
	return not _ram.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
