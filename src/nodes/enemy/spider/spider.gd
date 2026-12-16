class_name Spider
extends Node2D
## Walks the outline of the tiles it was placed on and works its thread: drops on a player below, yo-yos on a rhythm, abseils between a ceiling and the floor below it, or swings; not an Enemy, as the pathfinder casts that group.

const Surface := preload("res://nodes/enemy/spider/spider_surface.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const Silk := preload("res://nodes/enemy/spider/spider_thread.gd")

enum State { STAND, WALK, PAUSE, TENSE, DROP, HANG, CLIMB, LOST, REAR, SWING }
enum Mode { AMBUSH, YOYO, ABSEIL, SWING }

const MODES: Array[String] = ["ambush", "yoyo", "abseil", "swing"]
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
const FOLDED: Array[Vector2] = [Vector2(9, 7), Vector2(4, 9), Vector2(-3, 9), Vector2(-8, 7), Vector2(8, -4), Vector2(3, -6), Vector2(-2, -6), Vector2(-7, -4)]
const SPREAD: Array[Vector2] = [Vector2(17, 11), Vector2(7, 17), Vector2(-6, 17), Vector2(-15, 12), Vector2(15, -9), Vector2(6, -14), Vector2(-5, -14), Vector2(-13, -9)]
const RAISED := Vector2(12.0, -12.0)
const MIRROR: Array[int] = [3, 2, 1, 0, 7, 6, 5, 4]
const OUTLINE: Array[Vector2] = [Vector2(5.5, 0.0), Vector2(0.0, -3.5), Vector2(-3.0, -6.0), Vector2(-16.0, -2.0), Vector2(-10.0, 2.5)]
const REAR_PIVOT := Vector2(-10.0, 0.0)
const REAR_PITCH := 0.35
const RISE_PITCH := 0.5
const PROBE_SPEED := 900.0
const PROBE_TAIL := 6.0
const BOUNCE := 3.0
const BOUNCE_RATE := 6.0
const BOUNCE_HZ := 3.0
const CLIMB_TURN := 18.0
const CLIMB_STROKE := 12.0
const CLIMB_REACH := 16.0
const GRIP := 0.65
const LAND_DISTANCE := 22.0
const GRAVITY := 980.0
const SWING_DRAG := 0.02
const SWING_PUSH_RATE := 10.0
const SWING_SUBSTEPS := 4
const SWEEP_STEP := 2.0
const SWITCH_EVERY := 4

## Px of outline it walks to each side of where it was placed; 0 keeps it in place. Yo-yo and swing spiders hold their place.
@export_range(0.0, 2000.0) var patrol_distance: float = 64.0
## Walking speed along the outline, px/s (about 20-90 looks right).
@export_range(5.0, 120.0) var walk_speed: float = 45.0
## Seconds it waits and turns at each end of the patrol.
@export_range(0.0, 5.0) var pause_time: float = 0.6
## Starts walking clockwise around the solid it stands on (rightwards on a floor, leftwards on a ceiling).
@export var clockwise: bool = true
## Horizontal px to either side of it within which a player below starts the drop.
@export_range(0.0, 200.0) var drop_width: float = 20.0
## Furthest px below its ceiling place that it drops and looks for the player; for abseil, the furthest it looks for the other surface.
@export_range(16.0, 600.0) var drop_range: float = 160.0
## Seconds it visibly tenses, and lets a strand fall, before every descent.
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
## ambush: drops on a player below. yoyo: drops and climbs on a fixed rhythm. abseil: lowers itself to the floor, walks it, and climbs back. swing: swings on a long thread.
@export_enum("ambush", "yoyo", "abseil", "swing") var thread: String = "ambush"
## Yo-yo: seconds from the start of one descent to the next.
@export_range(0.5, 20.0) var yoyo_period: float = 3.0
## Yo-yo: offset of its rhythm as a fraction of the period.
@export_range(0.0, 1.0) var yoyo_phase: float = 0.0
## Yo-yo: px below its ceiling place it descends to, less where a block is in the way.
@export_range(16.0, 600.0) var yoyo_depth: float = 96.0
## Yo-yo: seconds it hangs at the bottom; the climb speeds up when the period is too short for climb_speed.
@export_range(0.0, 10.0) var yoyo_hold: float = 0.4
## Abseil: seconds it walks a surface before it changes to the other.
@export_range(0.0, 30.0) var abseil_wait: float = 2.0
## Abseil: speed it lowers itself at, px/s.
@export_range(10.0, 600.0) var lower_speed: float = 110.0
## Swing: px of thread from its ceiling place to its body, less where a block is in the way.
@export_range(24.0, 600.0) var swing_length: float = 96.0
## Swing: amplitude either side of straight down, degrees, less where a block is in the way.
@export_range(0.0, 80.0) var swing_angle: float = 40.0
## Swing: where in its swing it starts, 0 to 1.
@export_range(0.0, 1.0) var swing_phase: float = 0.0

var home := Vector2.ZERO
var surface: RefCounted
var legs := Legs.new()
var silk := Silk.new()
var mode := Mode.AMBUSH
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
var descents := 0

var body_center := Vector2.ZERO
var body_angle := 0.0
var surface_normal := Vector2.UP
var thread_anchor_point := Vector2.ZERO
var on_thread := false
var swing_amplitude := 0.0
var swing_angle_now := 0.0

var _started := false
var _turned := false
var _touch_cooldown := 0.0
var _tick := 0
var _state_ticks := 0
var _u_body := 0.0
var _drop_top := Vector2.ZERO
var _drop_dir := Vector2.DOWN
var _drop_angle := 0.0
var _drop_length := 0.0
var _drop_travel := 0.0
var _top_angle := 0.0
var _land_angle := 0.0
var _landing := false
var _from_floor := false
var _turn := 0.0
var _climbed := 0.0
var _climb_speed := 70.0
var _hang_ticks := 0
var _bounce := 0.0
var _bounce_amp := 0.0
var _rear := 0.0
var _probe := 0.0
var _probe_limit := 0.0
var _probe_end := Vector2.ZERO
var _replanting := false
var _sway := 0.0
var _space_query := PhysicsShapeQueryParameters2D.new()
var _hit_shape := CircleShape2D.new()
var _reach_shape := CircleShape2D.new()
var _lag := 0.0
var _lag_speed := 0.0
var _pitch := 0.0
var _pitch_speed := 0.0
var _crouch := 0.0
var _visual_hub := Vector2.ZERO
var _visual_angle := 0.0
var _look := Vector2.ZERO
var _poles := PackedVector2Array()
var _targets := PackedVector2Array()
var _probe_query := PhysicsPointQueryParameters2D.new()
var _perches: Array[Perch] = []
var _perch := 0
var _perch_ticks := 0
var _target_perch := 0
var _target_s := 0.0
var _target_hub := Vector2.ZERO
var _yoyo_ticks := 1
var _yoyo_offset := 0
var _swing_anchor := Vector2.ZERO
var _swing_length := 0.0
var _omega := 0.0
var _hub_speed := Vector2.ZERO

@onready var visual: Node2D = $Visual


class Perch:
	var surface: RefCounted
	var s_min := 0.0
	var s_max := 0.0
	var circling := false
	var start_s := 0.0


func _ready() -> void:
	home = global_position
	_poles.resize(Legs.COUNT)
	_targets.resize(Legs.COUNT)
	_probe_query.collide_with_areas = true
	_probe_query.collide_with_bodies = false
	_probe_query.collision_mask = HAZARD_MASK
	_space_query.collision_mask = WORLD_MASK
	_hit_shape.radius = HIT_RADIUS
	_reach_shape.radius = Legs.UPPER + Legs.LOWER + 4.0


func _physics_process(delta: float) -> void:
	if not _started:
		_start()
	_tick += 1
	_state_ticks += 1
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_touch_cooldown = maxf(_touch_cooldown - delta, 0.0)
	state_time += delta
	match state:
		State.STAND, State.WALK, State.PAUSE:
			_patrol(delta)
		State.TENSE:
			_tense(delta)
		State.REAR:
			_rear_up(delta)
		State.DROP, State.HANG, State.CLIMB:
			_thread(delta)
		State.SWING:
			_swing(delta)
		State.LOST:
			_lost(delta)
	_update_silk(delta)
	_touch_player()
	visual.capture(self)


func _start() -> void:
	_started = true
	home = global_position
	mode = maxi(MODES.find(thread), 0) as Mode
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
	_prepare(traced)
	surface = traced
	legs.surface = surface
	s = surface.s_at_u(surface.start_u)
	_place_on_surface()
	if mode != Mode.AMBUSH and not _fits_mode(map):
		mode = Mode.AMBUSH
	_set_bounds()
	_perches = [_perch_here()]
	if mode == Mode.ABSEIL:
		_trace_other_perch(map)
	legs.plant_all(s)
	_place_hips()
	_choose_sides(true)
	_enter(_rest_state())
	_yoyo_ticks = maxi(_ticks(yoyo_period), _ticks(warn_time) + 8)
	_yoyo_offset = roundi(yoyo_phase * _yoyo_ticks)
	if mode == Mode.SWING:
		_start_swing()
	reset_physics_interpolation()


func _prepare(traced: RefCounted) -> void:
	traced.build_body_path(BODY_HEIGHT)
	traced.build_rest_offsets(Legs.REST)


func _fits_mode(map: TileMapLayer) -> bool:
	var on_ceiling := surface_normal.y >= CEILING
	match mode:
		Mode.YOYO, Mode.SWING:
			return on_ceiling
		Mode.ABSEIL:
			return (on_ceiling or surface_normal.y <= -CEILING) and _other_perch_point(map) != Vector2.INF
	return true


func _patrols() -> bool:
	return patrol_distance > 0.0 and (mode == Mode.AMBUSH or mode == Mode.ABSEIL)


func _rest_state() -> State:
	return State.WALK if _patrols() else State.STAND


func _set_bounds() -> void:
	s_min = s
	s_max = s
	circling = false
	if not _patrols():
		return
	if surface.closed and surface.length <= patrol_distance * 2.0:
		circling = true
		return
	var start_u: float = surface.body_u_at(s)
	var low: float = start_u - patrol_distance
	var high: float = start_u + patrol_distance
	if surface.closed:
		s_max = s + fposmod(surface.s_at_u(surface.wrap_u(high)) - s, surface.body_length)
		s_min = s - fposmod(s - surface.s_at_u(surface.wrap_u(low)), surface.body_length)
	else:
		s_max = maxf(s, surface.s_at_u(minf(high, surface.length - LEG_MARGIN)))
		s_min = minf(s, surface.s_at_u(maxf(low, LEG_MARGIN)))


func _perch_here() -> Perch:
	var perch := Perch.new()
	perch.surface = surface
	perch.s_min = s_min
	perch.s_max = s_max
	perch.circling = circling
	perch.start_s = s
	return perch


## The point straight above a floor place or below a ceiling place where the abseil's other surface is, or INF.
func _other_perch_point(map: TileMapLayer) -> Vector2:
	if map == null:
		return Vector2.INF
	var way := Vector2.DOWN if surface_normal.y >= CEILING else Vector2.UP
	var reach := _clear_run(body_center, way, drop_range + BODY_HEIGHT, 0.0)
	if reach >= drop_range + BODY_HEIGHT or reach < BODY_HEIGHT * 2.0 + 4.0:
		return Vector2.INF
	return body_center + way * reach


func _trace_other_perch(map: TileMapLayer) -> void:
	var point := _other_perch_point(map)
	var traced: RefCounted = Surface.new()
	if point == Vector2.INF or not traced.trace(map, point, patrol_distance + TRACE_MARGIN, SNAP_DISTANCE):
		mode = Mode.AMBUSH
		return
	_prepare(traced)
	var here := [surface, s, s_min, s_max, circling]
	surface = traced
	s = traced.s_at_u(traced.start_u)
	_set_bounds()
	_perches.append(_perch_here())
	surface = here[0]
	s = here[1]
	s_min = here[2]
	s_max = here[3]
	circling = here[4]


func _use_perch(index: int, at_s: float) -> void:
	_perch = index
	var perch := _perches[index]
	surface = perch.surface
	legs.surface = surface
	circling = perch.circling
	s_min = perch.s_min
	s_max = perch.s_max
	s = perch.start_s + surface.s_delta(perch.start_s, at_s) if surface.closed else at_s
	if not circling:
		s_min = minf(s_min, s)
		s_max = maxf(s_max, s)


func _enter(next: State) -> void:
	state = next
	state_time = 0.0
	_state_ticks = 0
	_turned = false
	if next == State.WALK:
		legs.turn = Legs.GROUP[3 if direction > 0 else 0]


func _ticks(seconds: float) -> int:
	return maxi(roundi(seconds * Engine.physics_ticks_per_second), 0)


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
	match mode:
		Mode.AMBUSH:
			if _can_drop():
				_begin_tense(_reach_below(drop_range))
		Mode.YOYO:
			if _yoyo_due():
				_begin_tense(_reach_below(yoyo_depth))
		Mode.ABSEIL:
			_perch_ticks += 1
			if _perch_ticks >= _ticks(abseil_wait) and _perch_ticks % SWITCH_EVERY == 0 and absf(facing) >= 1.0:
				if _plan_switch():
					if surface_normal.y >= CEILING:
						_begin_tense(_drop_length)
					else:
						_begin_rear()
				else:
					_steer_to_start()


func _hazard_ahead() -> bool:
	var u_probe: float = surface.wrap_u(_u_body + direction * HAZARD_PROBE)
	var edge: int = surface.edge_at(u_probe)
	_probe_query.position = surface.point_at(u_probe, edge) + surface.normals[edge] * 4.0
	return not get_world_2d().direct_space_state.intersect_point(_probe_query, 1).is_empty()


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
	_rear = move_toward(_rear, 0.0, delta * 3.0)
	var along := Vector2.from_angle(body_angle)
	var bob := 0.0
	for i in Legs.COUNT:
		if legs.mode[i] == Legs.Mode.STEPPING:
			bob += sin(PI * legs.step_time[i] / legs.step_duration[i]) * 0.22
	_visual_hub = body_center + along * _lag + surface_normal * (bob - _crouch)
	_visual_angle = body_angle + _pitch * facing
	_apply_rear()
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


## Tips the head away from the surface by `_rear` radians, turning about the abdomen.
func _apply_rear() -> void:
	if _rear <= 0.0:
		return
	var pivot := body_transform() * REAR_PIVOT
	var tilt := -_rear * _face()
	_visual_hub = pivot + (_visual_hub - pivot).rotated(tilt)
	_visual_angle += tilt


func _place_hips() -> void:
	var along := Vector2.from_angle(_visual_angle)
	legs.place_hips(_visual_hub, along, Vector2(along.y, -along.x))


func _choose_sides(force: bool) -> void:
	var along := Vector2.from_angle(_visual_angle)
	var up := Vector2(along.y, -along.x)
	var head := _head_direction()
	var bracing := state == State.TENSE or state == State.REAR
	for i in Legs.COUNT:
		if legs.mode[i] == Legs.Mode.FREE:
			_poles[i] = -head * 0.8 + (legs.foot[i] - _visual_hub).normalized() * 0.4 if not bracing else up
	if force:
		legs.side.fill(0.0)
	legs.choose_sides(_poles)
	if surface != null:
		legs.choose_surface_sides(body_center - surface_normal * BODY_HEIGHT, surface_normal, force)
	legs.update_bends(force, get_physics_process_delta_time())


func _face() -> float:
	return 1.0 if facing >= 0.0 else -1.0


func _head_direction() -> Vector2:
	return Vector2.from_angle(_visual_angle) * _face()


func body_transform() -> Transform2D:
	return Transform2D(_visual_angle, Vector2(_face(), 1.0), 0.0, _visual_hub)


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


## On the tick its rhythm starts the tell, warn_time before each descent.
func _yoyo_due() -> bool:
	return (_tick + _yoyo_offset) % _yoyo_ticks == posmod(_yoyo_ticks - _ticks(warn_time), _yoyo_ticks)


## How far below its place the body can drop through the world, at most `most` px.
func _reach_below(most: float) -> float:
	return maxf(most * _cast_fraction(body_center, Vector2(0.0, most)) - 0.5, 0.0)


## Whether the body can move straight from one surface place to another without hitting anything in the world on the way.
func _path_clear(from: Vector2, to: Vector2) -> bool:
	var span := from.distance_to(to)
	return span >= 1.0 and _cast_fraction(from, to - from) * span >= span - 1.0


func _cast_fraction(from: Vector2, motion: Vector2) -> float:
	_space_query.shape = _hit_shape
	_space_query.transform = Transform2D(0.0, from)
	_space_query.motion = motion
	var fractions := get_world_2d().direct_space_state.cast_motion(_space_query)
	_space_query.motion = Vector2.ZERO
	return fractions[0] if not fractions.is_empty() else 1.0


func _begin_tense(reach: float) -> void:
	_enter(State.TENSE)
	var front := 0 if facing > 0.0 else 3
	legs.release(front)
	legs.release(front + 4)
	_probe = 0.0
	_probe_limit = reach
	silk.attach(Silk.PROBE, _visual_hub, body_center, Vector2.ZERO, true)


func _tense(delta: float) -> void:
	legs.update_surface(body_center, s, s, direction, false, 0.1, delta)
	facing = move_toward(facing, direction, delta * 2.0 / TURN_TIME)
	_spring_body(delta, false)
	var warn := maxf(warn_time, 0.01)
	var progress := state_time / warn
	var crouch_target := 3.5 - 2.0 * smoothstep(0.45, 1.0, progress)
	_crouch = minf(_crouch + delta * 3.5 / maxf(warn * 0.4, 0.01), crouch_target) if progress < 0.45 else move_toward(_crouch, crouch_target, delta * 10.0)
	_rear = REAR_PITCH * smoothstep(0.45, 1.0, progress)
	var shiver := sin(state_time * TAU * 13.0) * 0.6
	var along := Vector2.from_angle(body_angle)
	_visual_hub = body_center - surface_normal * _crouch + along * (_lag + shiver * 0.5) + surface_normal * shiver * 0.4
	_visual_angle = body_angle + _pitch * facing
	_apply_rear()
	_place_hips()
	_fill_raised()
	legs.update_free(_targets, _visual_hub, 18.0, delta, true)
	_look_at_player()
	_choose_sides(false)
	_grow_probe(delta, Vector2.DOWN, _probe_depth())
	if _state_ticks >= _ticks(warn_time):
		match mode:
			Mode.YOYO:
				_begin_yoyo_drop()
			Mode.ABSEIL:
				_begin_lower()
			_:
				_begin_drop()


func _probe_depth() -> float:
	if mode != Mode.AMBUSH:
		return _probe_limit
	var target := get_target()
	if target == null:
		return 0.0
	return clampf(target.global_position.y + PLAYER_CHEST.y - body_center.y, 0.0, _probe_limit)


func _grow_probe(delta: float, way: Vector2, depth: float) -> void:
	var speed := maxf(PROBE_SPEED, depth / maxf(warn_time * 0.5, 0.05))
	_probe = minf(_probe + speed * delta, depth)
	silk.hold(Silk.PROBE, _visual_hub, body_center + way * (_probe + (PROBE_TAIL if _probe >= depth else 0.0)))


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
	var safe := _cast_fraction(top, Vector2(0.0, bottom - top.y))
	_descend(top, maxf((bottom - top.y) * safe - 0.5, 0.0), Vector2.DOWN)
	_hang_ticks = _ticks(hang_time)
	_climb_speed = climb_speed


func _begin_yoyo_drop() -> void:
	var length := _reach_below(yoyo_depth)
	if length < 1.0:
		_cancel_tense()
		return
	_descend(body_center, length, Vector2.DOWN)
	var tps := Engine.physics_ticks_per_second
	var fall := ceili(length / drop_speed * tps)
	var spare := _yoyo_ticks - _ticks(warn_time) - fall - 3
	_hang_ticks = clampi(_ticks(yoyo_hold), 0, maxi(spare - 2, 0))
	_climb_speed = maxf(climb_speed, length * tps / maxi(spare - _hang_ticks, 1))


func _descend(top: Vector2, length: float, way: Vector2) -> void:
	_drop_top = top
	_drop_dir = way
	_drop_length = length
	_drop_travel = 0.0
	_drop_angle = _visual_angle
	_top_angle = body_angle
	_landing = false
	_from_floor = false
	_turn = 0.0
	_climbed = 0.0
	_bounce = 0.0
	_target_perch = _perch
	_target_s = s
	_probe_end = top + way * (length + PROBE_TAIL)
	thread_anchor_point = top - surface_normal * BODY_HEIGHT
	on_thread = true
	_replanting = false
	descents += 1
	legs.release_all()
	silk.attach(Silk.MAIN, thread_anchor_point, spinneret(), surface_normal)
	_enter(State.DROP)


func _cancel_tense() -> void:
	cooldown_left = attack_cooldown
	silk.cut(Silk.PROBE)
	legs.replant(s, 0.12)
	_enter(_rest_state())


## Finds where it can change to the abseil's other surface from here, straight above or below.
func _plan_switch() -> bool:
	var way := Vector2.DOWN if surface_normal.y >= CEILING else Vector2.UP
	if absf(surface_normal.y) < CEILING:
		return false
	var other_index := 1 - _perch
	var other: RefCounted = _perches[other_index].surface
	var hit := _vertical_hit(other, body_center, way, drop_range + BODY_HEIGHT)
	if hit.x < 0.0:
		return false
	var u: float = hit.x
	if not other.closed and (u < LEG_MARGIN or u > other.length - LEG_MARGIN):
		return false
	var target_s: float = other.s_at_u(u)
	var hub: Vector2 = other.body_point(target_s)
	var along := Vector2.from_angle(other.body_angle(target_s))
	if Vector2(along.y, -along.x).dot(-way) < CEILING:
		return false
	var span := body_center.distance_to(hub)
	if _clear_run(body_center, (hub - body_center) / span, span + HIT_RADIUS) < span + HIT_RADIUS - 1.0:
		return false
	if not _path_clear(body_center, hub):
		return false
	_target_perch = other_index
	_target_s = target_s
	_target_hub = hub
	_drop_length = span
	return true


## The outline point straight along `way` from `from` within `most` px: x is its u, or -1.
func _vertical_hit(outline: RefCounted, from: Vector2, way: Vector2, most: float) -> Vector2:
	var best := Vector2(-1.0, INF)
	var count: int = outline.normals.size()
	for k in count:
		var a: Vector2 = outline.points[k]
		var b: Vector2 = outline.points[(k + 1) % outline.points.size()]
		if absf(b.x - a.x) < 0.001 or from.x < minf(a.x, b.x) or from.x > maxf(a.x, b.x):
			continue
		if outline.normals[k].dot(way) > -CEILING:
			continue
		var f := (from.x - a.x) / (b.x - a.x)
		var y := lerpf(a.y, b.y, f)
		var distance := (y - from.y) * way.y
		if distance > 0.0 and distance <= most and distance < best.y:
			best = Vector2(outline.lengths[k] + a.distance_to(b) * f, distance)
	return best


func _steer_to_start() -> void:
	if circling or state != State.WALK:
		return
	var start_s := _perches[_perch].start_s
	var toward := signf(start_s - s)
	if toward != 0.0 and int(toward) != direction and absf(start_s - s) > 1.0:
		_enter(State.PAUSE)


func _begin_lower() -> void:
	var span := body_center.distance_to(_target_hub)
	if not _path_clear(body_center, _target_hub):
		_cancel_tense()
		_perch_ticks = 0
		return
	var target_s := _target_s
	var target_perch := _target_perch
	_descend(body_center, span, (_target_hub - body_center) / span)
	_target_s = target_s
	_target_perch = target_perch
	_land_angle = _perches[target_perch].surface.body_angle(target_s)
	_landing = true


func _land() -> void:
	silk.release(_hub_speed * 0.2)
	silk.cut(Silk.PROBE)
	on_thread = false
	_landing = false
	_use_perch(_target_perch, _target_s)
	_place_on_surface()
	legs.replant(s, 0.08)
	direction = 1 if facing >= 0.0 else -1
	_perch_ticks = 0
	cooldown_left = attack_cooldown
	_enter(_rest_state())
	var ahead := s_max - s if direction > 0 else s - s_min
	var behind := s - s_min if direction > 0 else s_max - s
	if state == State.WALK and not circling and ahead < behind:
		_enter(State.PAUSE)
		_turned = true
		direction = -direction
		state_time = maxf(pause_time - TURN_TIME * 1.25, 0.0)


func _begin_rear() -> void:
	_enter(State.REAR)
	var front := 0 if facing > 0.0 else 3
	legs.release(front)
	legs.release(front + 4)
	_probe = 0.0
	var other: RefCounted = _perches[_target_perch].surface
	var along := Vector2.from_angle(other.body_angle(_target_s))
	thread_anchor_point = _target_hub - Vector2(along.y, -along.x) * BODY_HEIGHT
	_probe_limit = body_center.distance_to(thread_anchor_point)
	silk.attach(Silk.PROBE, _visual_hub, _visual_hub, Vector2.ZERO, true)


func _rear_up(delta: float) -> void:
	legs.update_surface(body_center, s, s, direction, false, 0.1, delta)
	facing = move_toward(facing, direction, delta * 2.0 / TURN_TIME)
	_spring_body(delta, false)
	var progress := state_time / maxf(warn_time, 0.01)
	_crouch = 2.0 * smoothstep(0.0, 0.4, progress)
	_rear = RISE_PITCH * smoothstep(0.2, 1.0, progress)
	var shiver := sin(state_time * TAU * 13.0) * 0.5
	var along := Vector2.from_angle(body_angle)
	_visual_hub = body_center - surface_normal * _crouch + along * (_lag + shiver * 0.5)
	_visual_angle = body_angle + _pitch * facing
	_apply_rear()
	_place_hips()
	_fill_raised()
	legs.update_free(_targets, _visual_hub, 18.0, delta, true)
	_look_at_player()
	_choose_sides(false)
	if silk.is_on(Silk.PROBE):
		_grow_probe(delta, Vector2.UP, _probe_limit)
		if _probe >= _probe_limit:
			silk.cut(Silk.PROBE)
			silk.attach(Silk.MAIN, thread_anchor_point, spinneret(), -surface_normal)
	if _state_ticks >= _ticks(warn_time):
		_begin_rise()


func _begin_rise() -> void:
	var span := body_center.distance_to(_target_hub)
	if not _path_clear(body_center, _target_hub):
		silk.cut(Silk.PROBE)
		silk.cut(Silk.MAIN)
		_perch_ticks = 0
		legs.replant(s, 0.12)
		_enter(_rest_state())
		return
	var target_s := _target_s
	var target_perch := _target_perch
	var floor_angle := _visual_angle
	_descend(_target_hub, span, (body_center - _target_hub) / span)
	_target_s = target_s
	_target_perch = target_perch
	_top_angle = _perches[target_perch].surface.body_angle(target_s)
	_land_angle = floor_angle
	var along := Vector2.from_angle(_top_angle)
	thread_anchor_point = _target_hub - Vector2(along.y, -along.x) * BODY_HEIGHT
	silk.attach(Silk.MAIN, thread_anchor_point, spinneret(), -surface_normal)
	silk.cut(Silk.PROBE)
	_drop_travel = span
	_from_floor = true
	_climb_speed = climb_speed
	_rear = 0.0
	_enter(State.CLIMB)


func _thread(delta: float) -> void:
	var sway := 0.0
	match state:
		State.DROP:
			var speed := lower_speed if _landing else drop_speed
			_drop_travel = minf(_drop_travel + speed * delta, _drop_length)
			if _drop_travel >= _drop_length:
				if _landing:
					_place_on_thread(sway, delta)
					_land()
					_animate_surface(delta, false)
					return
				_enter(State.HANG)
				silk.cut(Silk.PROBE)
				_sway = _sway_room()
				_bounce = 0.0
				_bounce_amp = minf(BOUNCE, speed * 0.008)
		State.HANG:
			sway = sin(state_time * TAU / 1.6) * _sway * (1.0 - 0.4 * state_time / maxf(hang_time, 0.01))
			_bounce = _bounce_amp * exp(-state_time * BOUNCE_RATE) * absf(sin(state_time * TAU * BOUNCE_HZ))
			if _state_ticks >= _hang_ticks:
				_begin_climb()
		State.CLIMB:
			var step := _climb_speed * delta
			_drop_travel = maxf(_drop_travel - step, 0.0)
			_climbed += step
	_place_on_thread(sway, delta)

	if state == State.CLIMB and not _replanting and _drop_travel <= 12.0:
		_replanting = true
		if _target_perch != _perch:
			_use_perch(_target_perch, _target_s)
			var along := Vector2.from_angle(_top_angle)
			surface_normal = Vector2(along.y, -along.x)
		legs.replant(s, maxf(_drop_travel / _climb_speed, 0.1))
	if _replanting:
		legs.update_surface(body_center, s, s, direction, false, 0.1, delta)
	else:
		_fill_thread_pose()
	var rate := 30.0 if state == State.DROP else (40.0 if _gripping() else 14.0)
	legs.update_free(_targets, _visual_hub, rate, delta, _near_tiles())
	_place_hips()
	_look_at_player()
	_choose_sides(false)

	if state == State.DROP and silk.is_on(Silk.PROBE):
		if (_probe_end - _visual_hub).dot(_drop_dir) < 2.0:
			silk.cut(Silk.PROBE)
		else:
			silk.hold(Silk.PROBE, _visual_hub, _probe_end)
	if state == State.CLIMB and _drop_travel <= 0.0:
		on_thread = false
		silk.cut(Silk.MAIN)
		cooldown_left = attack_cooldown
		_place_on_surface()
		_perch_ticks = 0
		if _from_floor:
			direction = 1 if facing >= 0.0 else -1
		_enter(_rest_state())


func _begin_climb() -> void:
	_enter(State.CLIMB)
	_climbed = 0.0
	_bounce = 0.0
	_turn = _plan_turn()


## The way to turn head-up for the climb that keeps the body out of the tiles, 0 to climb head-down.
func _plan_turn() -> float:
	if _drop_length < ROTATE_DISTANCE * 2.0 + CLIMB_TURN:
		return 0.0
	var down := _head_down()
	for sign_ in [_face(), -_face()]:
		var clear := true
		for f in [0.25, 0.5, 0.75, 1.0]:
			var hub: Vector2 = _drop_top + _drop_dir * (_drop_length - CLIMB_TURN * f)
			if not _body_clear(hub, down - PI * sign_ * smoothstep(0.0, 1.0, f)):
				clear = false
				break
		if clear:
			return sign_
	return 0.0


func _head_down() -> float:
	return PI * 0.5 if facing >= 0.0 else -PI * 0.5


func _thread_angle() -> float:
	var down := _head_down()
	var up := down - PI * _face()
	match state:
		State.DROP:
			var angle := lerp_angle(_drop_angle, down, smoothstep(0.0, ROTATE_DISTANCE, _drop_travel))
			if _landing:
				angle = lerp_angle(angle, _land_angle, smoothstep(_drop_length - LAND_DISTANCE, _drop_length, _drop_travel))
			return angle
		State.CLIMB:
			var angle: float
			if _from_floor:
				angle = lerp_angle(_land_angle, up, smoothstep(0.0, CLIMB_TURN, _climbed))
			elif _turn != 0.0:
				angle = down - PI * _turn * smoothstep(0.0, CLIMB_TURN, _climbed)
			else:
				return lerp_angle(_top_angle, down, smoothstep(0.0, ROTATE_DISTANCE, _drop_travel))
			return lerp_angle(angle, _top_angle, 1.0 - smoothstep(0.0, ROTATE_DISTANCE, _drop_travel))
	return down


func _place_on_thread(sway: float, delta: float) -> void:
	var hub := _drop_top + _drop_dir * (_drop_travel - _bounce)
	var angle := _thread_angle()
	if sway != 0.0:
		hub = thread_anchor_point + (hub - thread_anchor_point).rotated(sway)
		angle += sway
	_hub_speed = (hub - body_center) / delta
	body_center = hub
	global_position = hub
	_spring_body(delta, false)
	_crouch = move_toward(_crouch, 0.0, delta * 20.0)
	_rear = 0.0
	_visual_hub = hub
	_visual_angle = angle


func _gripping() -> bool:
	return state == State.CLIMB and _drop_travel > ROTATE_DISTANCE and (_from_floor or (_turn != 0.0 and _climbed >= CLIMB_TURN * 0.6))


func _fill_thread_pose() -> void:
	match state:
		State.DROP:
			if _landing and _drop_length - _drop_travel < LAND_DISTANCE:
				_fill_rest_places(_perches[_target_perch].surface, _target_s, _land_angle)
			else:
				_fill_pose(FOLDED, State.DROP)
		State.HANG:
			_fill_pose(SPREAD, State.HANG)
		_:
			if _gripping():
				_fill_climb()
			elif _drop_travel <= ROTATE_DISTANCE and (_from_floor or _turn != 0.0):
				_fill_rest_places(_perches[_target_perch].surface, _target_s, _top_angle)
			else:
				_fill_pose(SPREAD, State.CLIMB)


## How far the spider may swing on its thread, in radians, without its body touching the terrain.
func _sway_room() -> float:
	var hang_length := maxf(_drop_length + BODY_HEIGHT, 8.0)
	var room := minf(0.08, 3.0 / hang_length)
	_space_query.shape = _hit_shape
	_space_query.transform = Transform2D(0.0, _drop_top + _drop_dir * _drop_travel)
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
	_space_query.shape = _reach_shape
	_space_query.transform = Transform2D(0.0, _visual_hub)
	return not get_world_2d().direct_space_state.intersect_shape(_space_query, 1).is_empty()


## Px a body `half_width` px to each side of its centre line can travel from `from` along `way` before touching a tile, at most `most`.
func _clear_run(from: Vector2, way: Vector2, most: float, half_width := HIT_RADIUS - 0.5) -> float:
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
func _body_clear(hub: Vector2, angle: float) -> bool:
	var xf := Transform2D(angle, Vector2(_face(), 1.0), 0.0, hub)
	for point in OUTLINE:
		if surface.is_solid(xf * point):
			return false
	var center := xf * HIT_CENTER
	for k in 8:
		if surface.is_solid(center + Vector2.from_angle(k * TAU / 8.0) * (HIT_RADIUS - 1.0)):
			return false
	return true


func _place_free(hub: Vector2, sway: float, delta: float) -> void:
	var turn := smoothstep(0.0, ROTATE_DISTANCE, _drop_travel)
	var angle := lerp_angle(_drop_angle, _head_down(), turn)
	if sway != 0.0:
		hub = thread_anchor_point + (hub - thread_anchor_point).rotated(sway)
		angle += sway
	body_center = hub
	_spring_body(delta, false)
	_crouch = move_toward(_crouch, 0.0, delta * 20.0)
	_visual_hub = hub
	_visual_angle = angle


## Which leg's pose a leg takes: poses are drawn for a spider facing +s, so one facing back uses the mirrored leg's.
func _pose_index(i: int) -> int:
	return i if facing >= 0.0 else MIRROR[i]


## 0 for the front pair, 3 for the rear pair.
func _rank(i: int) -> int:
	return _pose_index(i) % 4


func _fill_pose(pose: Array[Vector2], phase_state: State) -> void:
	var xf := body_transform()
	for i in Legs.COUNT:
		var local := pose[_pose_index(i)]
		if phase_state == State.HANG:
			local += Vector2(sin(state_time * 5.0 + i * 1.7), cos(state_time * 4.0 + i * 2.3)) * 1.2
		elif phase_state == State.CLIMB:
			var pump := sin(state_time * 14.0 + Legs.GROUP[i] * PI)
			local = local.lerp(FOLDED[_pose_index(i)], 0.35 + 0.3 * pump)
		_targets[i] = xf * local


func _fill_raised() -> void:
	var xf := body_transform()
	for i in Legs.COUNT:
		_targets[i] = xf * (RAISED if i < 4 else RAISED * Vector2(0.9, 0.85))


## Feet reach for the places they will stand on when it gets there.
func _fill_rest_places(outline: RefCounted, at_s: float, angle: float) -> void:
	var lift := Vector2.from_angle(angle).orthogonal() * 2.0
	for i in Legs.COUNT:
		var u: float = outline.rest_u(at_s, i)
		_targets[i] = outline.point_at(u, outline.edge_at(u)) + lift


## Front legs take the thread hand over hand, each gripping a point that stays put while the body climbs past it; the rear legs trail. Near and far legs straddle the thread, and each comes round to the side its place at the top is on before it gets there.
func _fill_climb() -> void:
	var up := (thread_anchor_point - _visual_hub).normalized()
	var across := up.orthogonal()
	var cycle := _climbed / CLIMB_STROKE
	var top_side := signf(Vector2.from_angle(_top_angle).dot(across))
	var straddle := 1.0 - 2.0 * smoothstep(ROTATE_DISTANCE, ROTATE_DISTANCE * 2.0, _drop_travel)
	for i in Legs.COUNT:
		var rank := _rank(i)
		var side := top_side * signf(Legs.REST[i])
		if side == 0.0:
			side = 1.0
		if i >= 4:
			side *= straddle
		if rank < 2:
			var p := fposmod(cycle + Legs.GROUP[i] * 0.5, 1.0)
			var reach := CLIMB_REACH - p * CLIMB_STROKE
			var out := 0.0
			if p >= GRIP:
				var q := (p - GRIP) / (1.0 - GRIP)
				reach = lerpf(CLIMB_REACH - GRIP * CLIMB_STROKE, CLIMB_REACH, smoothstep(0.0, 1.0, q))
				out = sin(q * PI) * 4.0
			_targets[i] = _visual_hub + up * (reach - rank * 3.0) + across * side * (1.5 + out)
		else:
			_targets[i] = _visual_hub - up * (6.0 + (rank - 2) * 8.0) + across * side * (10.0 - (rank - 2) * 6.0)


func _start_swing() -> void:
	_swing_anchor = body_center - surface_normal * BODY_HEIGHT
	var room := _clear_run(_swing_anchor + Vector2.DOWN * BODY_HEIGHT, Vector2.DOWN, swing_length + 8.0) + BODY_HEIGHT
	_swing_length = clampf(minf(swing_length, room - 8.0), BODY_HEIGHT + 8.0, maxf(swing_length, BODY_HEIGHT + 8.0))
	var limit := deg_to_rad(swing_angle)
	var amplitude := 0.0
	var step := deg_to_rad(1.0)
	while amplitude < limit:
		var next := minf(amplitude + step, limit)
		if not _swing_clear(next) or not _swing_clear(-next):
			amplitude = maxf(amplitude - step * 2.0, 0.0)
			break
		amplitude = next
	swing_amplitude = amplitude
	var k := GRAVITY / _swing_length
	var energy := k * (1.0 - cos(amplitude))
	swing_angle_now = amplitude * sin(TAU * swing_phase)
	_omega = signf(cos(TAU * swing_phase)) * sqrt(maxf(2.0 * (energy - k * (1.0 - cos(swing_angle_now))), 0.0))
	thread_anchor_point = _swing_anchor
	on_thread = true
	legs.release_all()
	_enter(State.SWING)
	_place_swing(0.0)
	_hub_speed = Vector2.ZERO
	_fill_swing()
	for i in Legs.COUNT:
		legs.foot[i] = _targets[i]
	_place_hips()
	_choose_sides(true)
	silk.attach(Silk.MAIN, _swing_anchor, spinneret(), surface_normal)


func _swing_clear(theta: float) -> bool:
	var way := Vector2(sin(theta), cos(theta))
	if not _body_clear(_swing_anchor + way * _swing_length, _head_down() - theta):
		return false
	var distance := 4.0
	while distance < _swing_length:
		if surface.is_solid(_swing_anchor + way * distance):
			return false
		distance += 4.0
	return true


func _swing(delta: float) -> void:
	var k := GRAVITY / _swing_length
	var energy := k * (1.0 - cos(swing_amplitude))
	var zone := minf(0.2, swing_amplitude * 0.4)
	var h := delta / SWING_SUBSTEPS
	for n in SWING_SUBSTEPS:
		_omega += (-k * sin(swing_angle_now) - SWING_DRAG * _omega) * h
		if absf(swing_angle_now) < zone and _omega != 0.0:
			var wanted := signf(_omega) * sqrt(maxf(2.0 * (energy - k * (1.0 - cos(swing_angle_now))), 0.0))
			_omega += (wanted - _omega) * minf(SWING_PUSH_RATE * h, 1.0)
		swing_angle_now += _omega * h
	_place_swing(delta)
	_fill_swing()
	legs.update_free(_targets, _visual_hub, 20.0, delta, _near_tiles())
	_place_hips()
	_look_at_player()
	_choose_sides(false)


func _place_swing(delta: float) -> void:
	var hub := _swing_anchor + Vector2(sin(swing_angle_now), cos(swing_angle_now)) * _swing_length
	if delta > 0.0:
		_hub_speed = (hub - body_center) / delta
	body_center = hub
	global_position = hub
	_visual_hub = hub
	_visual_angle = _head_down() - swing_angle_now


## Legs spread and trail against the swing; the front pair reaches into it where the swing gets its push.
func _fill_swing() -> void:
	var xf := body_transform()
	var drag := (-_hub_speed * 0.03).limit_length(6.0)
	var kick := absf(swing_angle_now) < minf(0.2, swing_amplitude * 0.4)
	for i in Legs.COUNT:
		var local := SPREAD[_pose_index(i)].lerp(FOLDED[_pose_index(i)], 0.25)
		var target := xf * local + drag
		if kick and _rank(i) == 0:
			target += _hub_speed.normalized() * 4.0
		_targets[i] = target


func _update_silk(delta: float) -> void:
	if on_thread and silk.is_on(Silk.MAIN):
		silk.hold(Silk.MAIN, thread_anchor_point, spinneret())
	silk.step(delta, _solid_at)


func _solid_at(point: Vector2) -> bool:
	return surface != null and surface.is_solid(point)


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


func mode_name() -> String:
	return MODES[mode]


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
