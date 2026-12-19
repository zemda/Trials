class_name Spider
extends Node2D
## Walks the outline of the tiles it was placed on and works its thread: drops on a player below, yo-yos on a rhythm, abseils between a ceiling and the floor below it, or swings. Not an Enemy, as the pathfinder casts that group.

## The FSM's states, in the order of its state nodes.
enum State { STAND, WALK, PAUSE, TENSE, DROP, HANG, CLIMB, LOST, REAR, SWING }

const MODES: Array[String] = ["ambush", "yoyo", "abseil", "swing"]
const MODE_TYPES: Array[GDScript] = [
	preload("res://nodes/enemy/spider/modes/spider_ambush_mode.gd"),
	preload("res://nodes/enemy/spider/modes/spider_yoyo_mode.gd"),
	preload("res://nodes/enemy/spider/modes/spider_abseil_mode.gd"),
	preload("res://nodes/enemy/spider/modes/spider_swing_mode.gd"),
]
const BODY_HEIGHT := 8.0
const HIT_RADIUS := 8.0
const HIT_CENTER := Vector2(-5.0, -1.0)
const SPINNERET := Vector2(-15.5, -1.5)
const SNAP_DISTANCE := 24.0
const TRACE_MARGIN := 80.0
const LEG_MARGIN := 34.0
const WORLD_MASK := 1 | 1024
const PLAYER_CHEST := Vector2(0.0, -14.0)
const CEILING := 0.75
const TOUCH_COOLDOWN := 0.5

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

var state: State = State.STAND:
	get:
		return fsm.current_state.state_index as State
var home := Vector2.ZERO
var mode: SpiderMode
var player: Player
var surface: SpiderSurface
var perches: Array[SpiderPerch] = []
var perch_index := 0
var s := 0.0
var direction := 1
var circling := false
var s_min := 0.0
var s_max := 0.0
var body_center := Vector2.ZERO
var body_angle := 0.0
var body_u := 0.0
var surface_normal := Vector2.UP
var body_speed := Vector2.ZERO
var thread_anchor_point := Vector2.ZERO
var on_thread := false
var swing_amplitude := 0.0
var swing_angle_now := 0.0
var state_time := 0.0
var state_ticks := 0
var cooldown_left := 0.0
var touches := 0
var descents := 0
var legs := SpiderLegs.new()
var silk := SpiderSilk.new()
var descent := SpiderDescent.new()
var senses: SpiderSenses
var body: SpiderBody

var _started := false
var _touch_cooldown := 0.0
var _tick := 0
var _perch_ticks := 0
var _yoyo_ticks := 1
var _yoyo_offset := 0
var _omega := 0.0

@onready var visual: SpiderVisual = $Visual
@onready var fsm: FSM = $FSM


func _init() -> void:
	senses = SpiderSenses.new(self)
	body = SpiderBody.new(self, legs)


func _ready() -> void:
	home = global_position
	fsm.set_host(self)


func respawn_position() -> Vector2:
	return home


func _physics_process(delta: float) -> void:
	if not _started:
		_start()
	_tick += 1
	state_ticks += 1
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_touch_cooldown = maxf(_touch_cooldown - delta, 0.0)
	state_time += delta
	player = senses.find_player()
	fsm.step(delta)
	_update_silk(delta)
	_touch_player()
	visual.capture(self)


func _start() -> void:
	_started = true
	home = global_position
	mode = _mode_named(thread)
	direction = 1 if clockwise else -1
	body.facing = direction
	var map := SpiderTiles.find_tile_map(self, terrain)
	var traced := trace_surface(map, home) if map != null else null
	if traced == null:
		_go(&"LOST")
		return
	surface = traced
	legs.surface = traced
	s = traced.s_at_u(traced.start_u)
	place_on_surface()
	if not mode.fits(self, map):
		mode = _mode_named("ambush")
	perches = [perch_on(traced, s)]
	use_perch(0, s)
	if not mode.prepare(self, map):
		mode = _mode_named("ambush")
	legs.plant_all(s)
	body.place_hips()
	body.pick_sides(true, false, 0.0)
	_yoyo_ticks = maxi(_ticks(yoyo_period), _ticks(warn_time) + 8)
	_yoyo_offset = roundi(yoyo_phase * _yoyo_ticks)
	if patrols():
		legs.lead(direction)
	_go(&"SWING" if mode.swings() else rest_state())
	reset_physics_interpolation()


func _mode_named(kind: String) -> SpiderMode:
	var index := maxi(MODES.find(kind), 0)
	var made: SpiderMode = MODE_TYPES[index].new()
	made.name = MODES[index]
	return made


func _go(named: StringName) -> void:
	fsm.change_state_to(fsm.states[named])


func trace_surface(map: TileMapLayer, near: Vector2) -> SpiderSurface:
	var traced := SpiderSurface.new()
	if not traced.trace(map, near, patrol_distance + TRACE_MARGIN, SNAP_DISTANCE):
		return null
	traced.build_body_path(BODY_HEIGHT)
	traced.build_rest_offsets(SpiderLegs.REST)
	return traced


func perch_on(outline: SpiderSurface, start_s: float) -> SpiderPerch:
	return SpiderPerch.new(outline, start_s, patrol_distance if patrols() else 0.0)


func use_perch(index: int, at_s: float) -> void:
	perch_index = index
	var perch := perches[index]
	surface = perch.surface
	legs.surface = surface
	circling = perch.circling
	s_min = perch.s_min
	s_max = perch.s_max
	s = perch.start_s + surface.s_delta(perch.start_s, at_s) if surface.closed else at_s
	if not circling:
		s_min = minf(s_min, s)
		s_max = maxf(s_max, s)


func place_on_surface() -> void:
	body_center = surface.body_point(s)
	body_angle = surface.body_angle(s)
	var along := Vector2.from_angle(body_angle)
	surface_normal = Vector2(along.y, -along.x)
	body_u = surface.body_u_at(s)
	global_position = body_center


func move_body(hub: Vector2, delta: float) -> void:
	if delta > 0.0:
		body_speed = (hub - body_center) / delta
	body_center = hub
	global_position = hub


func patrols() -> bool:
	return patrol_distance > 0.0 and mode.patrols()


func rest_state() -> StringName:
	return &"WALK" if patrols() else &"STAND"


## Hangs the body on a new thread from `top`, `length` px along `way`.
func start_descent(top: Vector2, length: float, way: Vector2) -> void:
	descent.begin(top, length, way, body.angle, body_angle)
	descent.to_perch = perch_index
	descent.to_s = s
	thread_anchor_point = top - surface_normal * BODY_HEIGHT
	on_thread = true
	descents += 1
	legs.release_all()
	silk.attach(SpiderSilk.MAIN, thread_anchor_point, spinneret(), surface_normal)


func _ticks(seconds: float) -> int:
	return maxi(roundi(seconds * Engine.physics_ticks_per_second), 0)


func _update_silk(delta: float) -> void:
	if on_thread and silk.is_on(SpiderSilk.MAIN):
		silk.hold(SpiderSilk.MAIN, thread_anchor_point, spinneret())
	silk.step(delta, _solid_at)


func _solid_at(point: Vector2) -> bool:
	return surface != null and surface.is_solid(point)


func _touch_player() -> void:
	if player == null or _touch_cooldown > 0.0:
		return
	var center := body.transform() * HIT_CENTER
	if not senses.touches(player, center):
		return
	touches += 1
	_touch_cooldown = TOUCH_COOLDOWN
	if lethal:
		player.die()
		return
	var away := signf(player.global_position.x - center.x)
	if away == 0.0:
		away = signf(body.facing)
	player.knockback((Vector2(away, 0.0) + Vector2(0.0, -0.35)).normalized(), knockback_force)
	var camera := player.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(2.0, 0.12)


## Where the thread is fixed while the spider hangs on it.
func thread_anchor() -> Vector2:
	return thread_anchor_point


## Current thread length from its anchor to the spinnerets, 0 while walking.
func thread_length() -> float:
	if not on_thread:
		return 0.0
	return thread_anchor_point.distance_to(spinneret())


func has_thread() -> bool:
	return on_thread


func spinneret() -> Vector2:
	return body.transform() * SPINNERET


func body_transform() -> Transform2D:
	return body.transform()


func state_name() -> StringName:
	return fsm.current_state.state_name


func mode_name() -> String:
	return mode.name


## Whether it braces for a trip on the thread.
func bracing() -> bool:
	return fsm.current_state is SpiderBraceState


## Hip, knee and foot of every leg at this tick, as the legs are drawn.
func leg_joints() -> Array[PackedVector2Array]:
	var hips := PackedVector2Array()
	var knees := PackedVector2Array()
	var feet := PackedVector2Array()
	for i in SpiderLegs.COUNT:
		hips.append(legs.hip[i])
		knees.append(SpiderLegs.knee(legs.hip[i], legs.foot[i], legs.bend(i)))
		feet.append(SpiderLegs.reached_foot(legs.hip[i], legs.foot[i], legs.bend(i)))
	return [hips, knees, feet]
