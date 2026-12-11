class_name Rope
extends Node2D
## A rope hanging from this node's position that the player can grab, swing
## on, climb and jump off. The player's SWINGING state reads the input and
## calls grab(), swing(), jump_impulse() and let_go().
##
## The rope itself is a chain of points joined by distance constraints,
## integrated with verlet and solved several times per physics frame, pinned
## at the anchor. A held rope carries the player as the heavy end of a
## pendulum: while the rope is taut the player moves on the circle around the
## anchor (angle and angular velocity are integrated directly, so the swing
## neither gains nor loses energy by itself), the rope above the hands follows
## the straight line and the part below trails freely. The rope pulls but
## never pushes: closer to the anchor than the held length it goes slack and
## the player falls freely until it is taut again. The player moves through
## its own move_and_slide, so tiles stop the swing.

const GROUP := &"ropes"
## Height of the player's hands above its origin (the feet), px.
const GRIP_HEIGHT := 15.0
const LINK_TEXTURE := preload("res://assets/sprites/player/hook/link.png")
## Centre of a link sprite seen from the link's upper point, in the link's
## frame (+y runs down the rope); the sprite is drawn upside down. This is how
## the old rigid-body segments drew their links. Plain, untinted links are what
## tells a rope apart from the tinted chains, which cannot be grabbed.
const LINK_SPRITE_OFFSET := Vector2(-0.5, 4.0)
## Closer to the held length than this, the rope counts as taut, px.
const TAUT_TOLERANCE := 0.5
## A free rope whose points all move less than this per frame (px) for
## SLEEP_FRAMES frames stops simulating until it is grabbed again.
const SLEEP_DISTANCE := 0.01
const SLEEP_FRAMES := 30

@export_range(1, 20) var segment_count: int = 5
## Rest length of one link, px.
@export_range(1.0, 100.0) var segment_spacing: float = 6.0
@export var settings: RopeSettings

var _points := PackedVector2Array()
var _previous := PackedVector2Array()
var _gravity := Vector2.ZERO
var _asleep := false
var _still_frames := 0
var _ray_query := PhysicsRayQueryParameters2D.new()

var _holder: Player = null
## Rope length between the anchor and the hands, px.
var _held_length := 0.0
var _taut := false
## While taut: angle of the hands from straight below the anchor (positive to
## the right) where they are now, its rate, and the pendulum radius of the
## last step. While slack: the free velocity of the hands.
var _angle := 0.0
var _angular_velocity := 0.0
var _radius := 0.0
var _slack_velocity := Vector2.ZERO
var _last_hands := Vector2.ZERO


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


func _physics_process(delta: float) -> void:
	if _holder != null and not is_instance_valid(_holder):
		_holder = null
	# A held rope is stepped by swing(), after the player has moved this frame,
	# so the rope and the hands never drift a frame apart.
	if _holder != null or _asleep:
		return
	_step_points(delta)
	_update_sleep()
	queue_redraw()


func _draw() -> void:
	var half_size := LINK_TEXTURE.get_size() / 2.0
	for i in segment_count:
		var start := to_local(_points[i])
		var link := to_local(_points[i + 1]) - start
		var angle := 0.0 if link.is_zero_approx() else link.angle() - PI / 2.0
		draw_set_transform(start + LINK_SPRITE_OFFSET.rotated(angle), angle + PI)
		draw_texture(LINK_TEXTURE, -half_size)
	draw_set_transform(Vector2.ZERO)


## The rope whose grab zone the player's body touches, nearest to its hands,
## or null when none is in reach.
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


## True when the player's collision box overlaps the grab circle of a link,
## the same zone the old segments' Area2D covered.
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


## The hands may hold the top of the last link, as on the old rope.
func max_held_length() -> float:
	return (segment_count - 1) * segment_spacing


## Effective gravity of the swing for the given player, px/s^2.
func swing_gravity(player: Player) -> Vector2:
	return player.get_gravity() * player.movement_data.gravity_scale * settings.gravity_scale


## Starts holding the rope at the point nearest to the player's hands. The
## player keeps its velocity: the rope takes away only the part that would
## stretch it.
func grab(player: Player) -> void:
	_holder = player
	_asleep = false
	_still_frames = 0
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


## One physics frame of holding the rope, called after the player moved.
## input_axis pumps (-1 left .. 1 right), climb_axis climbs (-1 up .. 1 down).
## Returns the velocity the player should move with next.
func swing(input_axis: float, climb_axis: float, delta: float) -> Vector2:
	var anchor := global_position
	var hands := hands_of(_holder)
	var gravity := swing_gravity(_holder)
	_read_back_motion(hands, anchor, delta)
	_last_hands = hands

	_held_length = clampf(_held_length + climb_axis * settings.climb_speed * delta,
			min_held_length(), max_held_length())

	var target: Vector2
	if _taut:
		target = _swing_taut(hands - anchor, input_axis, gravity, delta) + anchor
	else:
		target = _fall_slack(hands, anchor, gravity, delta)

	_step_points(delta)
	queue_redraw()
	var velocity := (target - hands) / delta
	# A tile the body ran into this frame takes away the speed into it, so the
	# next frame does not push into it again (the swing state already learnt
	# from the motion that got blocked).
	for i in _holder.get_slide_collision_count():
		var normal := _holder.get_slide_collision(i).get_normal()
		velocity -= normal * minf(velocity.dot(normal), 0.0)
	return velocity


## The velocity added on jumping off: up, plus a push along the horizontal
## swing direction that grows with the swing speed.
func jump_impulse(swing_velocity: Vector2) -> Vector2:
	var forward := clampf(swing_velocity.x * settings.jump_forward_gain,
			-settings.jump_forward_max, settings.jump_forward_max)
	return Vector2(forward, -settings.jump_up_speed)


## Releases the player. The rope keeps swinging on its own.
func let_go() -> void:
	_holder = null
	_taut = false
	_still_frames = 0


## Positions of the rope points from the anchor to the free end, global.
func point_positions() -> PackedVector2Array:
	return _points.duplicate()


## Largest difference between a link's length and its rest length, as a share
## of segment_spacing. While held, the hands split the held link in two.
func max_link_error() -> float:
	var worst := 0.0
	var links := _links()
	for i in links.size():
		var link: Vector3 = links[i]
		var a := _node_position(int(link.x))
		var b := _node_position(int(link.y))
		worst = maxf(worst, absf(a.distance_to(b) - link.z) / segment_spacing)
	return worst


## Switches to the pendulum. offset is where the hands are now, radius the
## pendulum radius they are moving to; only the velocity along the circle is
## kept.
func _set_taut(offset: Vector2, velocity: Vector2, radius: float) -> void:
	_taut = true
	_angle = atan2(offset.x, offset.y)
	_radius = maxf(radius, 0.001)
	_angular_velocity = velocity.dot(_tangent(_angle)) / maxf(offset.length(), 0.001)


## Turns the motion the player actually made (it may have been stopped by a
## tile) back into the swing state, so blocked motion is lost.
func _read_back_motion(hands: Vector2, anchor: Vector2, delta: float) -> void:
	var offset := hands - anchor
	if _taut:
		if offset.length() < _held_length - TAUT_TOLERANCE:
			_taut = false
			_slack_velocity = (hands - _last_hands) / delta
			return
		var angle := atan2(offset.x, offset.y)
		_angular_velocity = wrapf(angle - _angle, -PI, PI) / delta
		_angle = angle
	else:
		_slack_velocity = (hands - _last_hands) / delta


## Pendulum step while the rope is taut. Returns the hands' target offset from
## the anchor.
func _swing_taut(offset: Vector2, input_axis: float, gravity: Vector2, delta: float) -> Vector2:
	var distance := offset.length()
	# Hands further out than the held length (just grabbed off-centre) are
	# pulled in at a limited speed instead of snapping.
	var radius := _held_length
	if distance > _held_length:
		radius = maxf(_held_length, distance - settings.grab_pull_speed * delta)
	# The rope pulls along itself, so climbing keeps the angular momentum about
	# the anchor: a shorter rope swings faster.
	_angular_velocity *= pow(_radius / radius, 2.0)
	_radius = radius

	var tangent := _tangent(_angle)
	var acceleration := gravity.dot(tangent)
	if input_axis != 0.0:
		var push := input_axis * settings.pump_acceleration * tangent.x
		# Pumping builds the swing only up to max_swing_angle; braking always works.
		var brakes := push * _angular_velocity <= 0.0
		if brakes or _swing_energy(radius, gravity) < _energy_cap(radius, gravity):
			acceleration += push
	_angular_velocity += acceleration / radius * delta
	_angular_velocity *= 1.0 - settings.swing_damping * delta
	_bleed_overswing(radius, gravity, delta)

	# Gravity plus centripetal force: below zero the rope cannot hold the player
	# on the circle any more and goes slack.
	var outward := Vector2(sin(_angle), cos(_angle))
	if radius * _angular_velocity * _angular_velocity + gravity.dot(outward) < 0.0:
		_taut = false
		_slack_velocity = tangent * radius * _angular_velocity
		return offset + _slack_velocity * delta

	# _angle stays where the hands are; the next frame reads back where they got.
	var next_angle := _angle + _angular_velocity * delta
	return Vector2(sin(next_angle), cos(next_angle)) * radius


## Free fall while the rope is slack; it catches the player again (taking away
## the outward speed) once the hands reach the held length.
func _fall_slack(hands: Vector2, anchor: Vector2, gravity: Vector2, delta: float) -> Vector2:
	_slack_velocity += gravity * delta
	_slack_velocity *= 1.0 - settings.swing_damping * delta
	var target := hands + _slack_velocity * delta
	var offset := target - anchor
	if offset.length() > _held_length:
		_set_taut(hands - anchor, _slack_velocity, _held_length)
		target = anchor + offset.normalized() * _held_length
	return target


## Kinetic plus potential energy per unit mass, zero at rest below the anchor.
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


## Direction of increasing angle at the given angle.
func _tangent(angle: float) -> Vector2:
	return Vector2(cos(angle), -sin(angle))


# --- Rope points ---

## Advances the rope points one physics frame: verlet, world collision for the
## free points, constraint passes, then exact lengths down the free end.
func _step_points(delta: float) -> void:
	var anchor := global_position
	var gravity_step := _gravity * delta * delta
	var before := _points.duplicate()
	for i in range(1, _points.size()):
		var current := _points[i]
		_points[i] = current + (current - _previous[i]) * settings.free_damping + gravity_step
		_previous[i] = current
	_points[0] = anchor
	_previous[0] = anchor

	var held_links := _held_links()
	if _holder != null and _taut:
		# The taut part lies on the straight line; _previous keeps last frame's
		# positions, so after a release it carries on with the swing's velocity.
		var direction := (hands_of(_holder) - anchor).normalized()
		for i in range(1, held_links + 1):
			_points[i] = anchor + direction * (i * segment_spacing)

	_collide_with_world(before, held_links)
	var links := _links()
	for iteration in settings.solver_iterations:
		_solve_links(links)
	_straighten_free_end(held_links)


## Number of whole links between the anchor and the hands (0 when not held).
func _held_links() -> int:
	if _holder == null:
		return 0
	return mini(int(floor(_held_length / segment_spacing)), segment_count)


## Pins the rope to the hands while held.
func _grip_position() -> Vector2:
	var anchor := global_position
	var hands := hands_of(_holder)
	if _taut:
		return anchor + (hands - anchor).normalized() * _held_length
	return hands


## Constraint list as Vector3(node a, node b, rest length). Nodes are point
## indices; while held, node -1 is the grip, which splits the held link.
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


## Whether the solver may move a node: the anchor, the grip and the taut part
## are fixed.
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


## Sets every link below the fixed part to its exact length, walking down from
## the anchor (free rope) or from the grip (held rope), so the free end never
## stretches. A slack span between anchor and grip is left to the solver.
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


## Keeps free points from passing through tiles: a point whose move this frame
## crossed a solid stops on its surface and loses the speed into it.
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


func _update_sleep() -> void:
	var moved := 0.0
	for i in _points.size():
		moved = maxf(moved, _points[i].distance_to(_previous[i]))
	_still_frames = _still_frames + 1 if moved < SLEEP_DISTANCE else 0
	if _still_frames >= SLEEP_FRAMES:
		_asleep = true
		_previous = _points.duplicate()


func _link_centre(link: int) -> Vector2:
	var span := _points[link + 1] - _points[link]
	var angle := 0.0 if span.is_zero_approx() else span.angle() - PI / 2.0
	return _points[link] + LINK_SPRITE_OFFSET.rotated(angle)


## Length along the rope from the anchor to the point nearest to the given one.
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
