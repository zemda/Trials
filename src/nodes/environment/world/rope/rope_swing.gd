class_name RopeSwing
extends RefCounted

const TAUT_TOLERANCE := 0.5
const MIN_FREE_LENGTH := 1.0

var holder: Player = null
var held_length := 0.0
var taut := false
var bends: RopeBends

var _rope: Rope
var _angle := 0.0
var _angular_velocity := 0.0
var _radius := 0.0
var _slack_velocity := Vector2.ZERO
var _last_hands := Vector2.ZERO


func _init(rope: Rope) -> void:
	_rope = rope
	bends = RopeBends.new(rope.settings.world_collision_mask)


func grab(player: Player, length: float) -> void:
	holder = player
	held_length = length
	bends.clear()
	var hands := Rope.hands_of(player)
	_last_hands = hands
	var offset := hands - _rope.global_position
	var moving_inward := player.velocity.dot(offset) < 0.0
	if offset.length() >= held_length - TAUT_TOLERANCE and not moving_inward:
		_set_taut(offset, player.velocity, offset.length())
	else:
		taut = false
		_slack_velocity = player.velocity


func is_held() -> bool:
	return holder != null


func hands_at() -> Vector2:
	return Rope.hands_of(holder)


func let_go() -> void:
	holder = null
	taut = false
	bends.clear()


func swing(input_axis: float, climb_axis: float, delta: float) -> Vector2:
	var pivot := _pivot()
	var hands := Rope.hands_of(holder)
	var gravity := _rope.swing_gravity(holder)
	var wind := WindZone.wind_at(hands) if WindZone.any() else Vector2.ZERO
	_read_back_motion(hands, pivot, delta)
	var hands_before := _last_hands
	_last_hands = hands
	if _rope.is_long():
		_update_bends(hands_before, hands)
		pivot = _pivot()

	held_length = clampf(held_length + climb_axis * _rope.settings.climb_speed * delta,
			_shortest_grip(), _rope.max_held_length())

	var target: Vector2
	if taut:
		target = _swing_taut(hands - pivot, input_axis, gravity, wind, delta) + pivot
	else:
		target = _fall_slack(hands, pivot, gravity, wind, delta)
	var velocity := (target - hands) / delta
	for i in holder.get_slide_collision_count():
		var normal := holder.get_slide_collision(i).get_normal()
		velocity -= normal * minf(velocity.dot(normal), 0.0)
	return velocity


func free_length() -> float:
	return maxf(held_length - bends.wrapped_length(), MIN_FREE_LENGTH)


func grip_position() -> Vector2:
	var pivot := _pivot()
	var hands := hands_at()
	if taut:
		return pivot + (hands - pivot).normalized() * free_length()
	return hands


func held_path() -> PackedVector2Array:
	var path := PackedVector2Array([_rope.global_position])
	path.append_array(bends.points())
	path.append(grip_position())
	return path


func _set_taut(offset: Vector2, velocity: Vector2, radius: float) -> void:
	taut = true
	_angle = atan2(offset.x, offset.y)
	_radius = maxf(radius, 0.001)
	_angular_velocity = velocity.dot(_tangent(_angle)) / maxf(offset.length(), 0.001)


func _read_back_motion(hands: Vector2, pivot: Vector2, delta: float) -> void:
	var offset := hands - pivot
	if taut:
		if offset.length() < free_length() - TAUT_TOLERANCE:
			taut = false
			_slack_velocity = (hands - _last_hands) / delta
			return
		var angle := atan2(offset.x, offset.y)
		_angular_velocity = wrapf(angle - _angle, -PI, PI) / delta
		_angle = angle
	else:
		_slack_velocity = (hands - _last_hands) / delta


func _swing_taut(offset: Vector2, input_axis: float, gravity: Vector2, wind: Vector2, delta: float) -> Vector2:
	var settings := _rope.settings
	var distance := offset.length()
	var radius := free_length()
	if distance > radius:
		radius = maxf(radius, distance - settings.grab_pull_speed * delta)
	_angular_velocity *= pow(_radius / radius, 2.0)
	_radius = radius

	var tangent := _tangent(_angle)
	var pull := gravity + wind
	var acceleration := pull.dot(tangent)
	if input_axis != 0.0:
		var push := input_axis * settings.pump_acceleration * tangent.x
		var brakes := push * _angular_velocity <= 0.0
		if brakes or _swing_energy(radius, gravity) < _energy_cap(radius, gravity):
			acceleration += push
	_angular_velocity += acceleration / radius * delta
	_angular_velocity *= 1.0 - settings.swing_damping * delta
	if bends.is_empty():
		_bleed_overswing(radius, gravity, delta)

	var outward := Vector2(sin(_angle), cos(_angle))
	if radius * _angular_velocity * _angular_velocity + pull.dot(outward) < 0.0:
		taut = false
		_slack_velocity = tangent * radius * _angular_velocity
		return offset + _slack_velocity * delta

	# _angle stays at the hands, the next tick reads back where they got to
	var next_angle := _angle + _angular_velocity * delta
	return Vector2(sin(next_angle), cos(next_angle)) * radius


func _fall_slack(hands: Vector2, pivot: Vector2, gravity: Vector2, wind: Vector2, delta: float) -> Vector2:
	var settings := _rope.settings
	_slack_velocity += (gravity + wind) * delta
	_slack_velocity *= 1.0 - settings.swing_damping * delta
	var target := hands + _slack_velocity * delta
	var offset := target - pivot
	var length := free_length()
	if offset.length() > length:
		# hands past the held length get pulled in at grab_pull_speed, not snapped
		var radius := maxf(length, (hands - pivot).length() - settings.grab_pull_speed * delta)
		_set_taut(hands - pivot, _slack_velocity, radius)
		target = pivot + offset.normalized() * minf(offset.length(), radius)
	return target


func _pivot() -> Vector2:
	return bends.pivot(_rope.global_position)


func _shortest_grip() -> float:
	if bends.is_empty():
		return _rope.min_held_length()
	return maxf(_rope.min_held_length(), bends.wrapped_length() + RopeBends.MIN_BEND_RADIUS)


func _update_bends(from: Vector2, hands: Vector2) -> void:
	var before := _pivot()
	var velocity := _tangent(_angle) * _radius * _angular_velocity
	bends.update(_rope.get_world_2d().direct_space_state, _rope.global_position, from, hands, held_length)
	if _pivot().is_equal_approx(before) or not taut:
		return
	var offset := hands - _pivot()
	_angle = atan2(offset.x, offset.y)
	_radius = free_length()
	_angular_velocity = velocity.dot(_tangent(_angle)) / maxf(offset.length(), 0.001)


func _swing_energy(radius: float, gravity: Vector2) -> float:
	var speed := radius * _angular_velocity
	return 0.5 * speed * speed + gravity.length() * radius * (1.0 - cos(_angle))


func _energy_cap(radius: float, gravity: Vector2) -> float:
	return gravity.length() * radius * (1.0 - cos(deg_to_rad(_rope.settings.max_swing_angle)))


func _bleed_overswing(radius: float, gravity: Vector2, delta: float) -> void:
	var excess := _swing_energy(radius, gravity) - _energy_cap(radius, gravity)
	var kinetic := 0.5 * pow(radius * _angular_velocity, 2.0)
	if excess <= 0.0 or kinetic <= 0.0:
		return
	var remaining := maxf(kinetic - excess * minf(1.0, _rope.settings.overswing_bleed * delta), 0.0)
	_angular_velocity *= sqrt(remaining / kinetic)


static func _tangent(angle: float) -> Vector2:
	return Vector2(cos(angle), -sin(angle))
