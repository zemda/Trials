class_name Spider
extends Node2D
## Walks the outline of the tiles it was placed on and drops on a thread onto a player below; not an Enemy, as the pathfinder casts that group.

const Surface := preload("res://nodes/enemy/spider/spider_surface.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")

enum State { STAND, WALK, PAUSE, TENSE, DROP, HANG, CLIMB, LOST }

const BODY_HEIGHT := 8.0
const HIT_RADIUS := 8.0
const HIT_CENTER := Vector2(-5.0, -1.0)
const SPINNERET := Vector2(-15.5, -1.5)
const EYES := Vector2(2.0, -1.5)
const SNAP_DISTANCE := 24.0
const TRACE_MARGIN := 80.0
const LEG_MARGIN := 34.0
const HAZARD_PROBE := 36.0
const WORLD_MASK := 1 | 1024
const HAZARD_MASK := 4
const PLAYER_CHEST := Vector2(0.0, -14.0)
const CEILING := 0.75
const LOOK_RANGE := 170.0
const TURN_TIME := 0.24
const TOUCH_COOLDOWN := 0.5
const ROTATE_DISTANCE := 20.0
const FOLDED: Array[Vector2] = [Vector2(9, 7), Vector2(4, 9), Vector2(-3, 9), Vector2(-8, 7), Vector2(8, 5), Vector2(3, 7), Vector2(-2, 7), Vector2(-7, 5)]
const SPREAD: Array[Vector2] = [Vector2(17, 11), Vector2(7, 17), Vector2(-6, 17), Vector2(-15, 12), Vector2(15, -9), Vector2(6, -14), Vector2(-5, -14), Vector2(-13, -9)]
const RAISED := Vector2(12.0, -12.0)

## Px of outline it walks to each side of where it was placed; 0 keeps it in place.
@export_range(0.0, 2000.0) var patrol_distance: float = 64.0
## Walking speed along the outline, px/s (about 20-90 looks right).
@export_range(5.0, 120.0) var walk_speed: float = 45.0
## Seconds it waits and turns at each end of the patrol.
@export_range(0.0, 5.0) var pause_time: float = 0.6
## Starts walking clockwise around the solid it stands on (rightwards on a floor, leftwards on a ceiling).
@export var clockwise: bool = true
## Horizontal px to either side of it within which a player below starts the drop.
@export_range(0.0, 200.0) var drop_width: float = 20.0
## Furthest px below its ceiling place that it drops and looks for the player.
@export_range(16.0, 600.0) var drop_range: float = 160.0
## Seconds it visibly tenses before dropping.
@export_range(0.0, 3.0) var warn_time: float = 0.35
## Falling speed on the thread, px/s.
@export_range(50.0, 2000.0) var drop_speed: float = 420.0
## Seconds it hangs at the bottom of the thread.
@export_range(0.0, 10.0) var hang_time: float = 1.2
## Climbing speed back up the thread, px/s.
@export_range(10.0, 600.0) var climb_speed: float = 70.0
## Seconds after climbing back before it can drop again.
@export_range(0.0, 10.0) var attack_cooldown: float = 1.0
## Shove given to a player who touches its body.
@export_range(0.0, 400.0) var knockback_force: float = 60.0
## Touching the body kills instead of shoving.
@export var lethal: bool = false
## The tiles it walks on; when empty, the nearest collidable TileMapLayer around it.
@export var terrain: TileMapLayer

var home := Vector2.ZERO
var surface: RefCounted
var legs := Legs.new()
var state := State.STAND
var state_time := 0.0
var s := 0.0
var direction := 1
var facing := 1.0
var circling := false
var s_min := 0.0
var s_max := 0.0
var cooldown_left := 0.0
var touches := 0

var body_center := Vector2.ZERO
var body_angle := 0.0
var surface_normal := Vector2.UP
var thread_anchor_point := Vector2.ZERO
var on_thread := false

var _started := false
var _turned := false
var _touch_cooldown := 0.0
var _tick := 0
var _u_body := 0.0
var _drop_top := Vector2.ZERO
var _drop_angle := 0.0
var _drop_length := 0.0
var _drop_travel := 0.0
var _replanting := false
var _sway := 0.0
var _space_query := PhysicsShapeQueryParameters2D.new()
var _lag := 0.0
var _lag_speed := 0.0
var _pitch := 0.0
var _pitch_speed := 0.0
var _crouch := 0.0
var _visual_hub := Vector2.ZERO
var _visual_angle := 0.0
var _look := Vector2.ZERO
var _glow := 0.6
var _poles := PackedVector2Array()
var _targets := PackedVector2Array()
var _probe := PhysicsPointQueryParameters2D.new()

@onready var visual: Node2D = $Visual


func _ready() -> void:
	home = global_position
	_poles.resize(Legs.COUNT)
	_targets.resize(Legs.COUNT)
	_probe.collide_with_areas = true
	_probe.collide_with_bodies = false
	_probe.collision_mask = HAZARD_MASK
	_space_query.collision_mask = WORLD_MASK


func _physics_process(delta: float) -> void:
	if not _started:
		_start()
	_tick += 1
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_touch_cooldown = maxf(_touch_cooldown - delta, 0.0)
	state_time += delta
	match state:
		State.STAND, State.WALK, State.PAUSE:
			_patrol(delta)
		State.TENSE:
			_tense(delta)
		State.DROP, State.HANG, State.CLIMB:
			_thread(delta)
		State.LOST:
			_lost(delta)
	_touch_player()
	visual.capture(self)


func _start() -> void:
	_started = true
	home = global_position
	direction = 1 if clockwise else -1
	facing = direction
	var map := Surface.find_tile_map(self, terrain)
	var traced: RefCounted = Surface.new()
	if map == null or not traced.trace(map, home, patrol_distance + TRACE_MARGIN, SNAP_DISTANCE):
		_enter(State.LOST)
		_place_free(home, 0.0, 0.0)
		_fill_pose(SPREAD, State.HANG)
		legs.release_all()
		for i in Legs.COUNT:
			legs.foot[i] = _targets[i]
		_place_hips()
		_choose_sides(true)
		return
	surface = traced
	surface.build_body_path(BODY_HEIGHT)
	surface.build_rest_offsets(Legs.REST)
	legs.surface = surface
	s = surface.s_at_u(surface.start_u)
	_set_bounds()
	_place_on_surface()
	legs.plant_all(s)
	_place_hips()
	_choose_sides(true)
	_enter(State.STAND if patrol_distance <= 0.0 else State.WALK)
	reset_physics_interpolation()


func _set_bounds() -> void:
	s_min = s
	s_max = s
	circling = false
	if patrol_distance <= 0.0:
		return
	if surface.closed and surface.length <= patrol_distance * 2.0:
		circling = true
		return
	var low: float = surface.start_u - patrol_distance
	var high: float = surface.start_u + patrol_distance
	if surface.closed:
		s_max = s + fposmod(surface.s_at_u(surface.wrap_u(high)) - s, surface.body_length)
		s_min = s - fposmod(s - surface.s_at_u(surface.wrap_u(low)), surface.body_length)
	else:
		s_max = maxf(s, surface.s_at_u(minf(high, surface.length - LEG_MARGIN)))
		s_min = minf(s, surface.s_at_u(maxf(low, LEG_MARGIN)))


func _enter(next: State) -> void:
	state = next
	state_time = 0.0
	_turned = false


func _patrol(delta: float) -> void:
	var moving := false
	if state == State.WALK:
		var step := walk_speed * delta
		if circling:
			s += direction * step
			moving = true
		else:
			var limit := s_max if direction > 0 else s_min
			var left := (limit - s) * direction
			if left <= step:
				s = limit
				moving = left > 0.0
				_enter(State.PAUSE)
			else:
				s += direction * step
				moving = true
		if state == State.WALK and _hazard_ahead():
			_stop_at_hazard()
	elif state == State.PAUSE:
		if not _turned and state_time >= pause_time * 0.3:
			_turned = true
			direction = -direction
		if state_time >= pause_time:
			_enter(State.WALK)
	_place_on_surface()
	_animate_surface(delta, moving)
	if _can_drop():
		_enter(State.TENSE)
		var front := 0 if facing > 0.0 else 3
		legs.release(front)
		legs.release(front + 4)


func _hazard_ahead() -> bool:
	var u_probe: float = surface.wrap_u(_u_body + direction * HAZARD_PROBE)
	var edge: int = surface.edge_at(u_probe)
	_probe.position = surface.point_at(u_probe, edge) + surface.normals[edge] * 4.0
	return not get_world_2d().direct_space_state.intersect_point(_probe, 1).is_empty()


func _stop_at_hazard() -> void:
	if circling:
		circling = false
		if direction > 0:
			s_min = s - surface.body_length + LEG_MARGIN * 2.0
		else:
			s_max = s + surface.body_length - LEG_MARGIN * 2.0
	if direction > 0:
		s_max = s
	else:
		s_min = s
	_enter(State.PAUSE)


func _place_on_surface() -> void:
	body_center = surface.body_point(s)
	body_angle = surface.body_angle(s)
	var along := Vector2.from_angle(body_angle)
	surface_normal = Vector2(along.y, -along.x)
	_u_body = surface.body_u_at(s)
	global_position = body_center


func _step_duration() -> float:
	return clampf(Legs.LEAD / walk_speed * 1.3, 0.07, 0.14)


func _animate_surface(delta: float, moving: bool) -> void:
	var duration := _step_duration()
	var s_ahead := s + direction * walk_speed * duration if moving else s
	legs.update_surface(body_center, s, s_ahead, direction, moving, duration if moving else 0.1, delta)
	if state != State.TENSE:
		facing = move_toward(facing, direction, delta * 2.0 / TURN_TIME)
	_spring_body(delta, moving)
	_crouch = move_toward(_crouch, 0.0, delta * 20.0)
	var along := Vector2.from_angle(body_angle)
	var bob := 0.0
	for i in Legs.COUNT:
		if legs.mode[i] == Legs.Mode.STEPPING:
			bob += sin(PI * legs.step_time[i] / legs.step_duration[i]) * 0.22
	_visual_hub = body_center + along * _lag + surface_normal * (bob - _crouch)
	_visual_angle = body_angle + _pitch * facing
	_place_hips()
	_look_at_player()
	_choose_sides(false)


func _spring_body(delta: float, moving: bool) -> void:
	var lag_target := -direction * walk_speed * 0.035 if moving else 0.0
	var pitch_target := 0.07 if moving else 0.0
	var stiffness := 260.0
	var damping := 18.0
	_lag_speed += (stiffness * (lag_target - _lag) - damping * _lag_speed) * delta
	_lag += _lag_speed * delta
	_pitch_speed += (stiffness * (pitch_target - _pitch) - damping * _pitch_speed) * delta
	_pitch += _pitch_speed * delta


func _place_hips() -> void:
	var along := Vector2.from_angle(_visual_angle)
	legs.place_hips(_visual_hub, along, Vector2(along.y, -along.x))


func _choose_sides(force: bool) -> void:
	var along := Vector2.from_angle(_visual_angle)
	var up := Vector2(along.y, -along.x)
	var head := _head_direction()
	for i in Legs.COUNT:
		if legs.mode[i] == Legs.Mode.FREE:
			_poles[i] = -head * 0.8 + (legs.foot[i] - _visual_hub).normalized() * 0.4 if state != State.TENSE else up
	if force:
		legs.side.fill(0.0)
	legs.choose_sides(_poles)
	if surface != null:
		legs.choose_surface_sides(body_center - surface_normal * BODY_HEIGHT, surface_normal, force)
	legs.update_bends(force, get_physics_process_delta_time())


func _head_direction() -> Vector2:
	return Vector2.from_angle(_visual_angle) * (1.0 if facing >= 0.0 else -1.0)


func body_transform() -> Transform2D:
	return Transform2D(_visual_angle, Vector2(facing, 1.0), 0.0, _visual_hub)


func _look_at_player() -> void:
	var target := get_target()
	var wanted := Vector2.ZERO
	if target != null:
		var eyes := body_transform() * EYES
		var to_target := target.global_position + PLAYER_CHEST - eyes
		if to_target.length() < LOOK_RANGE:
			var local := body_transform().basis_xform_inv(to_target)
			wanted = local.normalized() * minf(1.0, local.length() / 12.0)
	_look = _look.move_toward(wanted, 0.2)


func get_target() -> Player:
	var target := GameManager.get_player()
	if target == null or not is_instance_valid(target) or target.is_dead or not target.is_inside_tree():
		return null
	return target


func _can_drop() -> bool:
	if cooldown_left > 0.0 or surface_normal.y < CEILING:
		return false
	var target := get_target()
	if target == null:
		return false
	var chest := target.global_position + PLAYER_CHEST
	var below := chest.y - body_center.y
	if absf(chest.x - body_center.x) > drop_width or below < HIT_RADIUS or below > drop_range:
		return false
	var ray := PhysicsRayQueryParameters2D.create(body_center, chest, WORLD_MASK)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _tense(delta: float) -> void:
	legs.update_surface(body_center, s, s, direction, false, 0.1, delta)
	facing = move_toward(facing, direction, delta * 2.0 / TURN_TIME)
	_spring_body(delta, false)
	_crouch = minf(_crouch + delta * 3.5 / maxf(warn_time * 0.4, 0.01), 3.5)
	var shiver := sin(state_time * TAU * 13.0) * 0.6
	var along := Vector2.from_angle(body_angle)
	_visual_hub = body_center - surface_normal * _crouch + along * (_lag + shiver * 0.5) + surface_normal * shiver * 0.4
	_visual_angle = body_angle + _pitch * facing
	_place_hips()
	_fill_raised()
	legs.update_free(_targets, _visual_hub, 18.0, delta, true)
	_look_at_player()
	_choose_sides(false)
	if state_time >= warn_time:
		_begin_drop()


func _begin_drop() -> void:
	var target := get_target()
	if target == null:
		_cancel_tense()
		return
	var top := body_center
	var bottom := minf(target.global_position.y + PLAYER_CHEST.y, top.y + drop_range)
	if bottom <= top.y + 1.0:
		_cancel_tense()
		return
	var shape := CircleShape2D.new()
	shape.radius = HIT_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, top)
	query.motion = Vector2(0.0, bottom - top.y)
	query.collision_mask = WORLD_MASK
	var fractions := get_world_2d().direct_space_state.cast_motion(query)
	var safe: float = fractions[0] if not fractions.is_empty() else 1.0
	_drop_top = top
	_drop_angle = body_angle
	_drop_length = maxf((bottom - top.y) * safe - 0.5, 0.0)
	_drop_travel = 0.0
	thread_anchor_point = top - surface_normal * BODY_HEIGHT
	on_thread = true
	_replanting = false
	legs.release_all()
	_enter(State.DROP)


func _cancel_tense() -> void:
	cooldown_left = attack_cooldown
	legs.replant(s, 0.12)
	_enter(State.WALK if patrol_distance > 0.0 else State.STAND)


func _thread(delta: float) -> void:
	var sway := 0.0
	match state:
		State.DROP:
			_drop_travel = minf(_drop_travel + drop_speed * delta, _drop_length)
			if _drop_travel >= _drop_length:
				_enter(State.HANG)
				_sway = _sway_room()
		State.HANG:
			var hang_length := maxf(_drop_length + BODY_HEIGHT, 8.0)
			sway = sin(state_time * TAU / 1.6) * _sway * (1.0 - 0.4 * state_time / maxf(hang_time, 0.01))
			if state_time >= hang_time:
				_enter(State.CLIMB)
		State.CLIMB:
			_drop_travel = maxf(_drop_travel - climb_speed * delta, 0.0)
	_place_free(_drop_top + Vector2(0.0, _drop_travel), sway, delta)
	global_position = body_center

	if state == State.CLIMB and not _replanting and _drop_travel <= 12.0:
		_replanting = true
		legs.replant(s, maxf(_drop_travel / climb_speed, 0.1))
	if _replanting:
		legs.update_surface(body_center, s, s, direction, false, 0.1, delta)
	else:
		var pose: Array[Vector2] = FOLDED if state == State.DROP else SPREAD
		_fill_pose(pose, state)
	legs.update_free(_targets, _visual_hub, 30.0 if state == State.DROP else 14.0, delta, _near_tiles())
	_place_hips()
	_look_at_player()
	_choose_sides(false)

	if state == State.CLIMB and _drop_travel <= 0.0:
		on_thread = false
		cooldown_left = attack_cooldown
		_place_on_surface()
		_enter(State.WALK if patrol_distance > 0.0 else State.STAND)


## How far the spider may swing on its thread, in radians, without its body touching the terrain.
func _sway_room() -> float:
	var hang_length := maxf(_drop_length + BODY_HEIGHT, 8.0)
	var room := minf(0.08, 3.0 / hang_length)
	var circle := CircleShape2D.new()
	circle.radius = HIT_RADIUS
	_space_query.shape = circle
	_space_query.transform = Transform2D(0.0, _drop_top + Vector2(0.0, _drop_travel))
	var space := get_world_2d().direct_space_state
	for side in [-1.0, 1.0]:
		_space_query.motion = Vector2(side * room * hang_length, 0.0)
		var fractions := space.cast_motion(_space_query)
		if not fractions.is_empty():
			room *= fractions[0]
	_space_query.motion = Vector2.ZERO
	return room


## Whether any terrain is within a leg's reach of the body.
func _near_tiles() -> bool:
	var circle := CircleShape2D.new()
	circle.radius = Legs.UPPER + Legs.LOWER + 4.0
	_space_query.shape = circle
	_space_query.transform = Transform2D(0.0, _visual_hub)
	return not get_world_2d().direct_space_state.intersect_shape(_space_query, 1).is_empty()


func _place_free(hub: Vector2, sway: float, delta: float) -> void:
	var turn := smoothstep(0.0, ROTATE_DISTANCE, _drop_travel)
	var hanging := PI * 0.5 if facing >= 0.0 else -PI * 0.5
	var angle := lerp_angle(_drop_angle, hanging, turn)
	if sway != 0.0:
		hub = thread_anchor_point + (hub - thread_anchor_point).rotated(sway)
		angle += sway
	body_center = hub
	_spring_body(delta, false)
	_crouch = move_toward(_crouch, 0.0, delta * 20.0)
	_visual_hub = hub
	_visual_angle = angle


func _fill_pose(pose: Array[Vector2], phase_state: State) -> void:
	var xf := body_transform()
	for i in Legs.COUNT:
		var local := pose[i]
		if phase_state == State.HANG:
			local += Vector2(sin(state_time * 5.0 + i * 1.7), cos(state_time * 4.0 + i * 2.3)) * 1.2
		elif phase_state == State.CLIMB:
			var pump := sin(state_time * 14.0 + Legs.GROUP[i] * PI)
			local = local.lerp(FOLDED[i], 0.35 + 0.3 * pump)
		_targets[i] = xf * local


func _fill_raised() -> void:
	var xf := body_transform()
	for i in Legs.COUNT:
		_targets[i] = xf * (RAISED if i < 4 else RAISED * Vector2(0.9, 0.85))


func _lost(delta: float) -> void:
	_place_free(home, 0.0, delta)
	_fill_pose(SPREAD, State.HANG)
	legs.update_free(_targets, _visual_hub, 10.0, delta, false)
	_place_hips()
	_choose_sides(false)


func _touch_player() -> void:
	var target := get_target()
	if target == null or _touch_cooldown > 0.0:
		return
	var center := body_transform() * HIT_CENTER
	if center.distance_squared_to(target.global_position) > 60.0 * 60.0:
		return
	var shape_node := target.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or not shape_node.shape is RectangleShape2D:
		return
	var half: Vector2 = (shape_node.shape as RectangleShape2D).size * 0.5
	var local := shape_node.global_transform.affine_inverse() * center
	var nearest := local.clamp(-half, half)
	if nearest.distance_to(local) > HIT_RADIUS:
		return
	touches += 1
	_touch_cooldown = TOUCH_COOLDOWN
	if lethal:
		target.die()
		return
	var away := signf(target.global_position.x - center.x)
	if away == 0.0:
		away = signf(facing)
	target.knockback((Vector2(away, 0.0) + Vector2(0.0, -0.35)).normalized(), knockback_force)
	var camera := target.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(2.0, 0.12)


## Where the thread is fixed while the spider hangs on it.
func thread_anchor() -> Vector2:
	return thread_anchor_point


## Current thread length from its anchor to the spinnerets, 0 while walking.
func thread_length() -> float:
	if not on_thread:
		return 0.0
	return thread_anchor_point.distance_to(body_transform() * SPINNERET)


func has_thread() -> bool:
	return on_thread


func spinneret() -> Vector2:
	return body_transform() * SPINNERET


func state_name() -> StringName:
	return StringName(State.keys()[state])


## Hip, knee and foot of every leg at this tick, as the legs are drawn.
func leg_joints() -> Array[PackedVector2Array]:
	var hips := PackedVector2Array()
	var knees := PackedVector2Array()
	var feet := PackedVector2Array()
	for i in Legs.COUNT:
		hips.append(legs.hip[i])
		knees.append(Legs.knee(legs.hip[i], legs.foot[i], legs.bend(i)))
		feet.append(Legs.reached_foot(legs.hip[i], legs.foot[i], legs.bend(i)))
	return [hips, knees, feet]
