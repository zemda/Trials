class_name Rope
extends Node2D

const GROUP := &"ropes"
const GRIP_HEIGHT := 15.0
const LINK_TEXTURE := preload("res://assets/sprites/player/hook/link.png")
const LINK_SPRITE_OFFSET := Vector2(-0.5, 4.0)
const TAUT_TOLERANCE := 0.5
const MIN_FREE_LENGTH := 1.0
const SLEEP_SPEED := 0.6
const SLEEP_TIME := 0.5
const DAMPING_STEP := 1.0 / 60.0
## Ropes with more links use the long-rope model; shorter ones keep the original solver untouched.
const LONG_ROPE_LINKS := 10
## Verlet with stiff links stays stable while 2 * links * g * step^2 / spacing is below 4; substeps keep it under this.
const STEP_STIFFNESS := 0.8
const NEWTON_PASSES := 6
const LINK_TOLERANCE := 0.01
const LINK_SOFTNESS := 0.0001
const RELATIVE_DAMPING := 0.3
## A held long rope bends around a tile corner only when the hands stay at least this far from it.
const MIN_BEND_RADIUS := 16.0
const MAX_BEND_CHANGES := 8
const MAX_BEND_CHAIN := 6
## Fast hands are checked for corners every this many px along their path in one tick.
const BEND_SAMPLE_SPACING := 8.0
const MAX_BEND_SAMPLES := 8
const REACH_GLOW := Color(0.55, 1.0, 0.8)
const REACH_GLOW_TIME := 0.1
const REACH_GLOW_OFFSETS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

@export_range(1, 100) var segment_count: int = 5
## Rest length of one link, px.
@export_range(1.0, 100.0) var segment_spacing: float = 6.0
@export var settings: RopeSettings

var _points := PackedVector2Array()
var _previous := PackedVector2Array()
var _drawn_from := PackedVector2Array()
var _drawn_from_tick := -1
var _gravity := Vector2.ZERO
var _asleep := false
var _sleep_wind := Vector2.ZERO
var _wind := Vector2.ZERO
var _still_frames := 0
var _ray_query := PhysicsRayQueryParameters2D.new()

var _holder: Player = null
var _held_length := 0.0
var _taut := false
var _angle := 0.0
var _angular_velocity := 0.0
var _radius := 0.0
var _slack_velocity := Vector2.ZERO
var _last_hands := Vector2.ZERO
var _substeps := 1
var _last_grip := Vector2.ZERO
var _origin := Vector2.ZERO
var _local := PackedVector2Array()
var _local_previous := PackedVector2Array()
var _bends: Array[Vector2] = []
var _bend_windings: Array[int] = []
var _bend_layers: Array[TileMapLayer] = []
var _bend_locals: Array[Vector2] = []
var _wrapped := 0.0
var _held_was_taut := false
var _reach_glow := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	if settings == null:
		settings = RopeSettings.new()
	_gravity = ProjectSettings.get_setting("physics/2d/default_gravity") \
			* ProjectSettings.get_setting("physics/2d/default_gravity_vector")
	_ray_query.collision_mask = settings.world_collision_mask
	_points.resize(segment_count + 1)
	for i in _points.size():
		_points[i] = global_position + Vector2(0.0, i * segment_spacing)
	_previous = _points.duplicate()
	_origin = global_position
	for point in _points:
		_local.append(point - _origin)
	_local_previous = _local.duplicate()


func _physics_process(delta: float) -> void:
	if _holder != null and not is_instance_valid(_holder):
		_holder = null
	_update_reach_glow(delta)
	# Stepped by swing() after the player has moved, so the rope and the hands stay in the same frame.
	if _asleep and WindZone.any() and WindZone.wind_at(_points[-1]) != _sleep_wind:
		_asleep = false
		_still_frames = 0
	if _holder != null or _asleep:
		return
	_step_points(delta)
	_update_sleep(delta)
	queue_redraw()


func _process(_delta: float) -> void:
	if is_physics_interpolated_and_enabled() and _drawn_from_tick >= Engine.get_physics_frames() - 1:
		queue_redraw()


func _draw() -> void:
	var points := _shown_points()
	if _reach_glow > 0.0:
		var glow := Color(REACH_GLOW, 0.7 * _reach_glow)
		for shift in REACH_GLOW_OFFSETS:
			_draw_links(points, shift, glow)
	_draw_links(points, Vector2.ZERO, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw_links(points: PackedVector2Array, shift: Vector2, colour: Color) -> void:
	var half_size := LINK_TEXTURE.get_size() / 2.0
	for i in segment_count:
		var start := to_local(points[i])
		var link := to_local(points[i + 1]) - start
		var angle := 0.0 if link.is_zero_approx() else link.angle() - PI / 2.0
		draw_set_transform(start + LINK_SPRITE_OFFSET.rotated(angle), angle + PI)
		draw_texture(LINK_TEXTURE, -half_size + shift, colour)


func _update_reach_glow(delta: float) -> void:
	var target := 1.0 if _holder == null and _player_in_reach() else 0.0
	if is_equal_approx(_reach_glow, target):
		return
	_reach_glow = move_toward(_reach_glow, target, delta / REACH_GLOW_TIME)
	queue_redraw()


func _player_in_reach() -> bool:
	var player := get_tree().get_first_node_in_group(&"Player") as Player
	if player == null or player.is_dead:
		return false
	var reach := segment_count * segment_spacing + 64.0
	if player.global_position.distance_squared_to(_points[0]) > reach * reach:
		return false
	return is_in_reach(player)


func _shown_points() -> PackedVector2Array:
	if not is_physics_interpolated_and_enabled() or _drawn_from_tick != Engine.get_physics_frames():
		return _points
	var fraction := Engine.get_physics_interpolation_fraction()
	var shown := PackedVector2Array()
	shown.resize(_points.size())
	for i in _points.size():
		shown[i] = _drawn_from[i].lerp(_points[i], fraction)
	return shown


static func find_in_reach(player: Player) -> Rope:
	var nearest: Rope = null
	var nearest_distance := INF
	for node in player.get_tree().get_nodes_in_group(GROUP):
		var rope := node as Rope
		if rope == null or rope.is_held() or not rope.is_in_reach(player):
			continue
		var distance := rope._distance_to_rope(hands_of(player))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = rope
	return nearest


static func hands_of(player: Player) -> Vector2:
	return player.global_position + Vector2(0.0, -GRIP_HEIGHT)


func is_in_reach(player: Player) -> bool:
	if min_held_length() > max_held_length():
		return false
	var body := player.get_node("CollisionShape2D") as CollisionShape2D
	var box := body.shape as RectangleShape2D
	if box == null:
		return false
	var half_size := box.size / 2.0
	var low := body.global_position - half_size
	var high := body.global_position + half_size
	var radius_squared := settings.grab_radius * settings.grab_radius
	for i in segment_count:
		var centre := _link_centre(i)
		if centre.clamp(low, high).distance_squared_to(centre) <= radius_squared:
			return true
	return false


func is_held() -> bool:
	return _holder != null


func is_taut() -> bool:
	return _taut


func held_length() -> float:
	return _held_length


func min_held_length() -> float:
	return settings.top_grip_link * segment_spacing


func max_held_length() -> float:
	return (segment_count - 1) * segment_spacing


func swing_gravity(player: Player) -> Vector2:
	return player.get_gravity() * player.movement_data.gravity_scale * settings.gravity_scale


func grab(player: Player) -> void:
	_holder = player
	_asleep = false
	_still_frames = 0
	_clear_bends()
	var hands := hands_of(player)
	_held_length = clampf(_nearest_length(hands), min_held_length(), max_held_length())
	_last_hands = hands
	var offset := hands - global_position
	var moving_inward := player.velocity.dot(offset) < 0.0
	if offset.length() >= _held_length - TAUT_TOLERANCE and not moving_inward:
		_set_taut(offset, player.velocity, offset.length())
	else:
		_taut = false
		_slack_velocity = player.velocity
	_last_grip = _grip_position()


func swing(input_axis: float, climb_axis: float, delta: float) -> Vector2:
	var pivot := _pivot()
	var hands := hands_of(_holder)
	var gravity := swing_gravity(_holder)
	_wind = WindZone.wind_at(hands) if WindZone.any() else Vector2.ZERO
	_read_back_motion(hands, pivot, delta)
	var hands_before := _last_hands
	_last_hands = hands
	if is_long():
		_update_bends(hands_before, hands)
		pivot = _pivot()

	_held_length = clampf(_held_length + climb_axis * settings.climb_speed * delta,
			_shortest_grip(), max_held_length())

	var target: Vector2
	if _taut:
		target = _swing_taut(hands - pivot, input_axis, gravity, delta) + pivot
	else:
		target = _fall_slack(hands, pivot, gravity, delta)

	_step_points(delta)
	queue_redraw()
	var velocity := (target - hands) / delta
	for i in _holder.get_slide_collision_count():
		var normal := _holder.get_slide_collision(i).get_normal()
		velocity -= normal * minf(velocity.dot(normal), 0.0)
	return velocity


func jump_impulse(swing_velocity: Vector2) -> Vector2:
	var forward := clampf(swing_velocity.x * settings.jump_forward_gain,
			-settings.jump_forward_max, settings.jump_forward_max)
	return Vector2(forward, -settings.jump_up_speed)


func let_go() -> void:
	_holder = null
	_taut = false
	_still_frames = 0
	_clear_bends()


## Corners the held rope is bent around, from the anchor towards the hands.
func bend_points() -> PackedVector2Array:
	return PackedVector2Array(_bends)


func point_positions() -> PackedVector2Array:
	return _points.duplicate()


func max_link_error(free_only := false) -> float:
	var worst := 0.0
	for link in _links():
		var a := int(link.x)
		var b := int(link.y)
		if free_only and not (_is_free(a) or _is_free(b)):
			continue
		worst = maxf(worst, absf(_node_position(a).distance_to(_node_position(b)) - link.z) / segment_spacing)
	return worst


func held_path() -> PackedVector2Array:
	return _held_path()


func wrapped_length() -> float:
	return _wrapped


func is_asleep() -> bool:
	return _asleep


func reach_glow() -> float:
	return _reach_glow


func nudge(per_tick: PackedVector2Array) -> void:
	_asleep = false
	_still_frames = 0
	if is_long():
		for i in _local_previous.size():
			_local_previous[i] -= per_tick[i] / _substeps
	else:
		for i in _previous.size():
			_previous[i] -= per_tick[i]


func _set_taut(offset: Vector2, velocity: Vector2, radius: float) -> void:
	_taut = true
	_angle = atan2(offset.x, offset.y)
	_radius = maxf(radius, 0.001)
	_angular_velocity = velocity.dot(_tangent(_angle)) / maxf(offset.length(), 0.001)


func _read_back_motion(hands: Vector2, pivot: Vector2, delta: float) -> void:
	var offset := hands - pivot
	if _taut:
		if offset.length() < _free_length() - TAUT_TOLERANCE:
			_taut = false
			_slack_velocity = (hands - _last_hands) / delta
			return
		var angle := atan2(offset.x, offset.y)
		_angular_velocity = wrapf(angle - _angle, -PI, PI) / delta
		_angle = angle
	else:
		_slack_velocity = (hands - _last_hands) / delta


func _swing_taut(offset: Vector2, input_axis: float, gravity: Vector2, delta: float) -> Vector2:
	var distance := offset.length()
	var radius := _free_length()
	if distance > radius:
		radius = maxf(radius, distance - settings.grab_pull_speed * delta)
	_angular_velocity *= pow(_radius / radius, 2.0)
	_radius = radius

	var tangent := _tangent(_angle)
	var acceleration := (gravity + _wind).dot(tangent)
	if input_axis != 0.0:
		var push := input_axis * settings.pump_acceleration * tangent.x
		var brakes := push * _angular_velocity <= 0.0
		if brakes or _swing_energy(radius, gravity) < _energy_cap(radius, gravity):
			acceleration += push
	_angular_velocity += acceleration / radius * delta
	_angular_velocity *= 1.0 - settings.swing_damping * delta
	if _bends.is_empty():
		_bleed_overswing(radius, gravity, delta)

	var outward := Vector2(sin(_angle), cos(_angle))
	if radius * _angular_velocity * _angular_velocity + (gravity + _wind).dot(outward) < 0.0:
		_taut = false
		_slack_velocity = tangent * radius * _angular_velocity
		return offset + _slack_velocity * delta

	# _angle stays where the hands are; the next frame reads back where they got.
	var next_angle := _angle + _angular_velocity * delta
	return Vector2(sin(next_angle), cos(next_angle)) * radius


func _fall_slack(hands: Vector2, pivot: Vector2, gravity: Vector2, delta: float) -> Vector2:
	_slack_velocity += (gravity + _wind) * delta
	_slack_velocity *= 1.0 - settings.swing_damping * delta
	var target := hands + _slack_velocity * delta
	var offset := target - pivot
	var free_length := _free_length()
	if offset.length() > free_length:
		# Hands grabbed beyond the held length are pulled in at a limited speed, never snapped.
		var radius := maxf(free_length, (hands - pivot).length() - settings.grab_pull_speed * delta)
		_set_taut(hands - pivot, _slack_velocity, radius)
		target = pivot + offset.normalized() * minf(offset.length(), radius)
	return target


func _pivot() -> Vector2:
	return _bends[-1] if not _bends.is_empty() else global_position


func _free_length() -> float:
	return maxf(_held_length - _wrapped, MIN_FREE_LENGTH)


func _shortest_grip() -> float:
	if _bends.is_empty():
		return min_held_length()
	return maxf(min_held_length(), _wrapped + MIN_BEND_RADIUS)


func _clear_bends() -> void:
	_bends.clear()
	_bend_windings.clear()
	_bend_layers.clear()
	_bend_locals.clear()
	_wrapped = 0.0


func _update_bends(from: Vector2, hands: Vector2) -> void:
	var before := _pivot()
	var velocity := _tangent(_angle) * _radius * _angular_velocity
	var space := get_world_2d().direct_space_state
	_follow_bend_layers()
	var samples := clampi(ceili(from.distance_to(hands) / BEND_SAMPLE_SPACING), 1, MAX_BEND_SAMPLES)
	for sample in range(1, samples + 1):
		var point := from.lerp(hands, float(sample) / samples)
		for change in MAX_BEND_CHANGES:
			if not (_try_unwrap(point, space) or _try_wrap(point, space)):
				break
	if _pivot().is_equal_approx(before):
		return
	if _taut:
		var offset := hands - _pivot()
		_angle = atan2(offset.x, offset.y)
		_radius = _free_length()
		_angular_velocity = velocity.dot(_tangent(_angle)) / maxf(offset.length(), 0.001)


## Bends ride along with a moving tile layer and go away with the tiles under them.
func _follow_bend_layers() -> void:
	for i in _bends.size():
		var layer := _bend_layers[i]
		var bend := layer.to_global(_bend_locals[i]) if is_instance_valid(layer) and layer.is_inside_tree() else Vector2.INF
		if not bend.is_finite() or not layer.collision_enabled or not TileCorners.is_solid_near(layer, bend, TileCorners.CORNER_PUSH + 1.0):
			_bends.resize(i)
			_bend_windings.resize(i)
			_bend_layers.resize(i)
			_bend_locals.resize(i)
			break
		_bends[i] = bend
	_measure_wrapped()


func _measure_wrapped() -> void:
	_wrapped = 0.0
	var previous := global_position
	for bend in _bends:
		_wrapped += previous.distance_to(bend)
		previous = bend


func _try_unwrap(hands: Vector2, space: PhysicsDirectSpaceState2D) -> bool:
	if _bends.is_empty():
		return false
	var last := _bends.size() - 1
	var previous := _bends[last - 1] if last > 0 else global_position
	var winding := signi(int(signf((_bends[last] - previous).cross(hands - _bends[last]))))
	if winding == 0 or winding == _bend_windings[last]:
		return false
	if TileCorners.segment_blocked(space, settings.world_collision_mask, hands, previous):
		return false
	_bends.remove_at(last)
	_bend_windings.remove_at(last)
	_bend_layers.remove_at(last)
	_bend_locals.remove_at(last)
	_measure_wrapped()
	return true


func _try_wrap(hands: Vector2, space: PhysicsDirectSpaceState2D) -> bool:
	var target := _pivot()
	var corners: Array[Vector2] = []
	var layers: Array[TileMapLayer] = []
	var from := hands
	for i in MAX_BEND_CHAIN:
		var hit := TileCorners.cast(space, settings.world_collision_mask, from, target)
		if hit.is_empty():
			break
		var hit_point: Vector2 = hit.position
		if hit_point.distance_to(target) < TileCorners.MIN_WRAP_DISTANCE or hit_point.distance_to(from) < TileCorners.MIN_WRAP_DISTANCE:
			break
		var layer := hit.collider as TileMapLayer
		if layer == null or not layer.is_in_group("Wrappable") or not TileCorners.is_solid_near(layer, hit_point, TileCorners.CORNER_PUSH + 1.0):
			break
		var corner := hit_point + (hit.normal as Vector2) * TileCorners.CORNER_PUSH
		var found := TileCorners.find(space, settings.world_collision_mask, layer, hit, from, target)
		if not found.is_empty():
			corner = found.position
		if corner.distance_to(target) < 1.0 or corner.distance_to(from) < 1.0:
			break
		corners.append(corner)
		layers.append(layer)
		from = corner
	if corners.is_empty():
		return false

	var path := _wrapped
	var previous := target
	for i in range(corners.size() - 1, -1, -1):
		path += previous.distance_to(corners[i])
		previous = corners[i]
	if _held_length - path < MIN_BEND_RADIUS:
		return false
	for i in range(corners.size() - 1, -1, -1):
		var before := target if i == corners.size() - 1 else corners[i + 1]
		var after := hands if i == 0 else corners[i - 1]
		var winding := signi(int(signf((corners[i] - before).cross(after - corners[i]))))
		_bends.append(corners[i])
		_bend_windings.append(winding if winding != 0 else 1)
		_bend_layers.append(layers[i])
		_bend_locals.append(layers[i].to_local(corners[i]))
	_measure_wrapped()
	return true


func _held_path() -> PackedVector2Array:
	var path := PackedVector2Array([global_position])
	path.append_array(PackedVector2Array(_bends))
	path.append(_grip_position())
	return path


func _along(path: PackedVector2Array, distance: float) -> Vector2:
	for i in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		if distance <= length or i == path.size() - 2:
			return path[i] + (path[i + 1] - path[i]).normalized() * distance
		distance -= length
	return path[-1]


func _swing_energy(radius: float, gravity: Vector2) -> float:
	var speed := radius * _angular_velocity
	return 0.5 * speed * speed + gravity.length() * radius * (1.0 - cos(_angle))


func _energy_cap(radius: float, gravity: Vector2) -> float:
	return gravity.length() * radius * (1.0 - cos(deg_to_rad(settings.max_swing_angle)))


func _bleed_overswing(radius: float, gravity: Vector2, delta: float) -> void:
	var excess := _swing_energy(radius, gravity) - _energy_cap(radius, gravity)
	var kinetic := 0.5 * pow(radius * _angular_velocity, 2.0)
	if excess <= 0.0 or kinetic <= 0.0:
		return
	var remaining := maxf(kinetic - excess * minf(1.0, settings.overswing_bleed * delta), 0.0)
	_angular_velocity *= sqrt(remaining / kinetic)


func _tangent(angle: float) -> Vector2:
	return Vector2(cos(angle), -sin(angle))


func is_long() -> bool:
	return segment_count > LONG_ROPE_LINKS


func _step_points(delta: float) -> void:
	if is_long():
		_step_long(delta)
		return
	var anchor := global_position
	var gravity_step := _gravity * delta * delta
	var damping := _tick_damping(delta)
	var windy := WindZone.any()
	var before := _points.duplicate()
	if _drawn_from_tick != Engine.get_physics_frames():
		_drawn_from = before
		_drawn_from_tick = Engine.get_physics_frames()
	for i in range(1, _points.size()):
		var current := _points[i]
		_points[i] = current + (current - _previous[i]) * damping + gravity_step
		if windy:
			_points[i] += WindZone.wind_at(current) * delta * delta
		_previous[i] = current
	_points[0] = anchor
	_previous[0] = anchor

	var held_links := _held_links()
	if _holder != null and _taut:
		var direction := (hands_of(_holder) - anchor).normalized()
		for i in range(1, held_links + 1):
			_points[i] = anchor + direction * (i * segment_spacing)

	_collide_with_world(before, held_links)
	var links := _links()
	for iteration in settings.solver_iterations:
		_solve_links(links)
	_straighten_free_end(held_links)


func _held_links() -> int:
	if _holder == null:
		return 0
	return mini(int(floor(_held_length / segment_spacing)), segment_count)


func _grip_position() -> Vector2:
	var pivot := _pivot()
	var hands := hands_of(_holder)
	if _taut:
		return pivot + (hands - pivot).normalized() * _free_length()
	return hands


func _links() -> Array[Vector3]:
	var links: Array[Vector3] = []
	var held := _holder != null
	var held_links := _held_links()
	var fraction := _held_length - held_links * segment_spacing
	for i in segment_count:
		if held and i == held_links:
			links.append(Vector3(i, -1, fraction))
			links.append(Vector3(-1, i + 1, segment_spacing - fraction))
		else:
			links.append(Vector3(i, i + 1, segment_spacing))
	return links


func _node_position(node: int) -> Vector2:
	return _grip_position() if node < 0 else _points[node]


func _is_free(node: int) -> bool:
	if node <= 0:
		return false
	if _holder != null and _taut and node <= _held_links():
		return false
	return true


func _solve_links(links: Array[Vector3]) -> void:
	for link in links:
		var a := int(link.x)
		var b := int(link.y)
		var free_a := _is_free(a)
		var free_b := _is_free(b)
		if not free_a and not free_b:
			continue
		var position_a := _node_position(a)
		var position_b := _node_position(b)
		var span := position_b - position_a
		var length := span.length()
		if length < 0.0001:
			continue
		var correction := span * ((length - link.z) / length)
		if free_a and free_b:
			_points[a] += correction * 0.5
			_points[b] -= correction * 0.5
		elif free_a:
			_points[a] += correction
		else:
			_points[b] -= correction


func _straighten_free_end(held_links: int) -> void:
	var previous := _points[0]
	var start := 1
	if _holder != null:
		previous = _grip_position()
		start = held_links + 1
	for i in range(start, _points.size()):
		var rest := segment_spacing
		if _holder != null and i == held_links + 1:
			rest = (held_links + 1) * segment_spacing - _held_length
		var span := _points[i] - previous
		if span.length() > 0.0001:
			_points[i] = previous + span.normalized() * rest
		previous = _points[i]


func _collide_with_world(before: PackedVector2Array, held_links: int) -> void:
	var space := get_world_2d().direct_space_state
	for i in range(1, _points.size()):
		if _holder != null and _taut and i <= held_links:
			continue
		if before[i].distance_squared_to(_points[i]) < 0.0001:
			continue
		_ray_query.from = before[i]
		_ray_query.to = _points[i]
		var hit := space.intersect_ray(_ray_query)
		if hit.is_empty():
			continue
		var normal: Vector2 = hit.normal
		_points[i] = hit.position + normal * 0.5
		var velocity := _points[i] - _previous[i]
		velocity -= normal * minf(velocity.dot(normal), 0.0)
		_previous[i] = _points[i] - velocity


func _step_long(delta: float) -> void:
	var before := _points.duplicate()
	if _drawn_from_tick != Engine.get_physics_frames():
		_drawn_from = before
		_drawn_from_tick = Engine.get_physics_frames()
	var stiffness := 2.0 * segment_count * _gravity.length() * delta * delta / segment_spacing
	_substeps = maxi(1, ceili(sqrt(stiffness / STEP_STIFFNESS)))
	var step := delta / _substeps
	var gravity_step := _gravity * step * step
	var windy := WindZone.any()
	var damping := pow(_tick_damping(delta), 1.0 / _substeps)

	var links := _links()
	var chain := PackedInt32Array([0])
	var rests := PackedFloat32Array()
	for link in links:
		chain.append(int(link.y))
		rests.append(link.z)
	var free := PackedByteArray()
	for node in chain:
		free.append(1 if _is_free(node) else 0)
	var start := _local.duplicate()
	var targets := _local.duplicate()
	var anchor := global_position - _origin
	var held := _holder != null
	if held and _taut:
		var path := _held_path()
		for i in range(1, _held_links() + 1):
			targets[i] = _along(path, i * segment_spacing) - _origin
	var grip_to := _grip_position() - _origin if held else Vector2.ZERO
	var grip_from := _last_grip - _origin if held else Vector2.ZERO
	if held and not _taut and _held_was_taut:
		_follow_the_grip((grip_to - grip_from) / _substeps)
	_held_was_taut = held and _taut

	var positions := PackedVector2Array()
	positions.resize(chain.size())
	var velocities := PackedVector2Array()
	velocities.resize(chain.size())
	for sub in _substeps:
		var share := float(sub + 1) / _substeps
		var grip_before := grip_from.lerp(grip_to, float(sub) / _substeps)
		for i in range(1, _local.size()):
			var current := _local[i]
			if _is_free(i):
				_local[i] = current + (current - _local_previous[i]) * damping + gravity_step
				if windy:
					_local[i] += WindZone.wind_at(_origin + current) * step * step
			else:
				_local[i] = start[i].lerp(targets[i], share)
			_local_previous[i] = current
		_local[0] = anchor
		_local_previous[0] = anchor
		var grip := grip_from.lerp(grip_to, share)
		for k in chain.size():
			positions[k] = grip if chain[k] < 0 else _local[chain[k]]
		_solve_chain(positions, free, rests)
		for k in chain.size():
			var node := chain[k]
			if node > 0 and free[k] == 1:
				_local[node] = positions[k]
			velocities[k] = grip - grip_before if node < 0 else _local[node] - _local_previous[node]
		_damp_relative_motion(chain, free, velocities)

	_collide_local(start)
	var collided := _local.duplicate()
	for k in chain.size():
		positions[k] = grip_to if chain[k] < 0 else _local[chain[k]]
	_solve_chain(positions, free, rests)
	for k in chain.size():
		if chain[k] > 0 and free[k] == 1:
			_local[chain[k]] = positions[k]
	_collide_local(collided)
	for i in _local.size():
		_points[i] = _origin + _local[i]
		_previous[i] = _origin + _local_previous[i]
	if held:
		_last_grip = grip_to + _origin


## A held part that goes slack moves on with the grip: a straight run between two fixed ends cannot absorb the swing.
func _follow_the_grip(grip_step: Vector2) -> void:
	var free_length := _free_length()
	for i in range(1, mini(_held_links(), segment_count) + 1):
		var share := clampf((i * segment_spacing - _wrapped) / free_length, 0.0, 1.0)
		_local_previous[i] = _local[i] - grip_step * share


func _solve_chain(positions: PackedVector2Array, free: PackedByteArray, rests: PackedFloat32Array) -> void:
	var start := 0
	while start < positions.size() - 1:
		var end := start + 1
		while end < positions.size() - 1 and free[end] == 1:
			end += 1
		if end - start > 1 or free[end] == 1:
			_solve_run(positions, free, rests, start, end)
		start = end


## Exact length projection of one run of free nodes between fixed ones: a tridiagonal system per Newton pass.
func _solve_run(positions: PackedVector2Array, free: PackedByteArray, rests: PackedFloat32Array, start: int, end: int) -> void:
	var count := end - start
	var normals := PackedVector2Array()
	normals.resize(count)
	var diagonal := PackedFloat64Array()
	diagonal.resize(count)
	var upper := PackedFloat64Array()
	upper.resize(count)
	var rhs := PackedFloat64Array()
	rhs.resize(count)
	var lambdas := PackedFloat64Array()
	lambdas.resize(count)
	for newton in NEWTON_PASSES:
		var worst := 0.0
		for k in count:
			var a := start + k
			var span := positions[a + 1] - positions[a]
			var length := span.length()
			normals[k] = span / length if length > 0.0001 else Vector2.ZERO
			rhs[k] = rests[a] - length
			worst = maxf(worst, absf(rhs[k]))
			diagonal[k] = free[a] + free[a + 1] + LINK_SOFTNESS
		if worst < LINK_TOLERANCE:
			return
		for k in count - 1:
			upper[k] = -free[start + k + 1] * normals[k].dot(normals[k + 1])
		upper[count - 1] = 0.0
		for k in range(1, count):
			var factor := upper[k - 1] / diagonal[k - 1]
			diagonal[k] -= factor * upper[k - 1]
			rhs[k] -= factor * rhs[k - 1]
		lambdas[count - 1] = rhs[count - 1] / diagonal[count - 1]
		for k in range(count - 2, -1, -1):
			lambdas[k] = (rhs[k] - upper[k] * lambdas[k + 1]) / diagonal[k]
		for k in count:
			var a := start + k
			var push := normals[k] * lambdas[k]
			if free[a] == 1:
				positions[a] -= push
			if free[a + 1] == 1:
				positions[a + 1] += push


## Damps motion relative to the neighbours: kills zig-zag jitter, leaves a rigid swing alone.
func _damp_relative_motion(chain: PackedInt32Array, free: PackedByteArray, velocities: PackedVector2Array) -> void:
	var last := chain.size() - 1
	for k in range(1, chain.size()):
		if free[k] == 0:
			continue
		var target: Vector2
		if k < last:
			target = (velocities[k - 1] + velocities[k + 1]) * 0.5
		elif k >= 2:
			target = velocities[k - 1] * 2.0 - velocities[k - 2]
		else:
			continue
		var node := chain[k]
		_local_previous[node] = _local[node] - velocities[k].lerp(target, RELATIVE_DAMPING)


func _collide_local(from: PackedVector2Array) -> void:
	var space := get_world_2d().direct_space_state
	for i in range(1, _local.size()):
		if not _is_free(i) or from[i].distance_squared_to(_local[i]) < 0.0001:
			continue
		_ray_query.from = _origin + from[i]
		_ray_query.to = _origin + _local[i]
		var hit := space.intersect_ray(_ray_query)
		if hit.is_empty():
			continue
		var normal: Vector2 = hit.normal
		_local[i] = (hit.position as Vector2) - _origin + normal * 0.5
		var velocity := _local[i] - _local_previous[i]
		velocity -= normal * minf(velocity.dot(normal), 0.0)
		_local_previous[i] = _local[i] - velocity


func _tick_damping(delta: float) -> float:
	return pow(settings.free_damping, delta / DAMPING_STEP)


func _update_sleep(delta: float) -> void:
	var moved := 0.0
	if is_long():
		for i in _local.size():
			moved = maxf(moved, _local[i].distance_to(_local_previous[i]) * _substeps)
	else:
		for i in _points.size():
			moved = maxf(moved, _points[i].distance_to(_previous[i]))
	_still_frames = _still_frames + 1 if moved < SLEEP_SPEED * delta else 0
	if _still_frames >= roundi(SLEEP_TIME * Engine.physics_ticks_per_second):
		_asleep = true
		_sleep_wind = WindZone.wind_at(_points[-1]) if WindZone.any() else Vector2.ZERO
		_previous = _points.duplicate()
		_local_previous = _local.duplicate()


func _link_centre(link: int) -> Vector2:
	var span := _points[link + 1] - _points[link]
	var angle := 0.0 if span.is_zero_approx() else span.angle() - PI / 2.0
	return _points[link] + LINK_SPRITE_OFFSET.rotated(angle)


func _nearest_length(point: Vector2) -> float:
	var best_length := 0.0
	var best_distance := INF
	for i in segment_count:
		var a := _points[i]
		var span := _points[i + 1] - a
		var t := clampf((point - a).dot(span) / maxf(span.length_squared(), 0.0001), 0.0, 1.0)
		var distance := point.distance_squared_to(a + span * t)
		if distance < best_distance:
			best_distance = distance
			best_length = (i + t) * segment_spacing
	return best_length


func _distance_to_rope(point: Vector2) -> float:
	var best := INF
	for i in segment_count:
		var a := _points[i]
		var span := _points[i + 1] - a
		var t := clampf((point - a).dot(span) / maxf(span.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, point.distance_to(a + span * t))
	return best
