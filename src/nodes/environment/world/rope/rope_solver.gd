@abstract
class_name RopeSolver
extends RefCounted

const SLEEP_SPEED := 0.6
const SLEEP_TIME := 0.5
const DAMPING_STEP := 1.0 / 60.0

var points := PackedVector2Array()
var asleep := false

var _rope: Rope
var _swing: RopeSwing
var _count := 0
var _spacing := 0.0
var _gravity := Vector2.ZERO
var _ray_query := PhysicsRayQueryParameters2D.new()
var _still_ticks := 0
var _sleep_wind := Vector2.ZERO


func _init(rope: Rope, swing: RopeSwing) -> void:
	_rope = rope
	_swing = swing
	_count = rope.segment_count
	_spacing = rope.segment_spacing
	_gravity = ProjectSettings.get_setting("physics/2d/default_gravity") \
			* ProjectSettings.get_setting("physics/2d/default_gravity_vector")
	_ray_query.collision_mask = rope.settings.world_collision_mask
	points.resize(_count + 1)
	for i in points.size():
		points[i] = rope.global_position + Vector2(0.0, i * _spacing)


@abstract func step(delta: float) -> void


# per_tick[i] is added to the velocity of point i, px per tick
@abstract func nudge(per_tick: PackedVector2Array) -> void


@abstract func _fastest_move() -> float


@abstract func _settle() -> void


func start_holding() -> void:
	pass


func wake() -> void:
	asleep = false
	_still_ticks = 0


func wake_if_wind_changed() -> void:
	if asleep and WindZone.any() and WindZone.wind_at(points[-1]) != _sleep_wind:
		wake()


func update_sleep(delta: float) -> void:
	_still_ticks = _still_ticks + 1 if _fastest_move() < SLEEP_SPEED * delta else 0
	if _still_ticks >= roundi(SLEEP_TIME * Engine.physics_ticks_per_second):
		asleep = true
		_sleep_wind = WindZone.wind_at(points[-1]) if WindZone.any() else Vector2.ZERO
		_settle()


func max_link_error(free_only := false) -> float:
	var worst := 0.0
	for link in _links():
		var a := int(link.x)
		var b := int(link.y)
		if free_only and not (_is_free(a) or _is_free(b)):
			continue
		worst = maxf(worst, absf(_node_position(a).distance_to(_node_position(b)) - link.z) / _spacing)
	return worst


func nearest_length(point: Vector2) -> float:
	var link := _nearest_link(point)
	return (link + _offset_on(link, point)) * _spacing


func distance_to(point: Vector2) -> float:
	return point.distance_to(_closest_on(_nearest_link(point), point))


func _held() -> bool:
	return _swing.holder != null


func _held_links() -> int:
	if not _held():
		return 0
	return mini(int(floor(_swing.held_length / _spacing)), _count)


# x and y are the end nodes (-1 is the grip), z the rest length
func _links() -> Array[Vector3]:
	var links: Array[Vector3] = []
	var held := _held()
	var held_links := _held_links()
	var fraction := _swing.held_length - held_links * _spacing
	for i in _count:
		if held and i == held_links:
			links.append(Vector3(i, -1, fraction))
			links.append(Vector3(-1, i + 1, _spacing - fraction))
		else:
			links.append(Vector3(i, i + 1, _spacing))
	return links


func _node_position(node: int) -> Vector2:
	return _swing.grip_position() if node < 0 else points[node]


func _is_free(node: int) -> bool:
	if node <= 0:
		return false
	return not (_held() and _swing.taut and node <= _held_links())


func _tick_damping(delta: float) -> float:
	return pow(_rope.settings.free_damping, delta / DAMPING_STEP)


func _collide(current: PackedVector2Array, previous: PackedVector2Array, from: PackedVector2Array, offset: Vector2) -> void:
	var space := _rope.get_world_2d().direct_space_state
	for i in range(1, current.size()):
		if not _is_free(i) or from[i].distance_squared_to(current[i]) < 0.0001:
			continue
		_ray_query.from = offset + from[i]
		_ray_query.to = offset + current[i]
		var hit := space.intersect_ray(_ray_query)
		if hit.is_empty():
			continue
		var normal: Vector2 = hit.normal
		current[i] = (hit.position as Vector2) - offset + normal * 0.5
		var velocity := current[i] - previous[i]
		velocity -= normal * minf(velocity.dot(normal), 0.0)
		previous[i] = current[i] - velocity


func _nearest_link(point: Vector2) -> int:
	var nearest := 0
	var best := INF
	for i in _count:
		var distance := point.distance_squared_to(_closest_on(i, point))
		if distance < best:
			best = distance
			nearest = i
	return nearest


func _offset_on(link: int, point: Vector2) -> float:
	var span := points[link + 1] - points[link]
	return clampf((point - points[link]).dot(span) / maxf(span.length_squared(), 0.0001), 0.0, 1.0)


func _closest_on(link: int, point: Vector2) -> Vector2:
	return points[link] + (points[link + 1] - points[link]) * _offset_on(link, point)
