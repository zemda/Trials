class_name Hound
extends Enemy

signal caught_player

const GROUP := &"hounds"
const WORLD_MASK := 1
const PREDICT_TICKS := 150
const PLANS_PER_TICK := 1
const LUNGE_ABOVE := 22.0
const LUNGE_BELOW := 10.0
const JAW_REACH := Vector2(10.0, -3.0)
const JAW_RADIUS := 5.0
const WAKE_RIPPLE_SPEED := 700.0
const WAKE_RIPPLE_BASE := 0.12
const LUNGE_TIME := 1.5
const LUNGE_MIN_AIM := 6.0
const LUNGE_MIN_FLIGHT := 0.15
const IMPACT_KEEP := 0.35

## Hounds with the same pack name wake together and share out the chase.
@export var pack: StringName = &""
## The player wakes it within this many pixels; 0 = only wake() does.
@export_range(0.0, 1000.0) var wake_range: float = 176.0
## A lunge that connects kills the player; off, it knocks them back.
@export var lethal: bool = true
## Draws the next steps of its route as a dotted line.
@export var show_route: bool = true
## It lunges when the player will be this close (px) by the time it lands, if they keep moving the same way; 0 = it never lunges.
@export_range(0.0, 160.0) var lunge_range: float = 48.0
## Seconds it crouches, aimed and readable, before the lunge leaves.
@export_range(0.05, 1.0) var lunge_warning: float = 0.25
## Horizontal speed of the lunge in px/s.
@export_range(100.0, 600.0) var lunge_speed: float = 220.0
## Seconds it stands winded after a lunge once its skid has stopped.
@export_range(0.0, 3.0) var recover_time: float = 0.45
## How hard a lunge throws the player when it is not lethal.
@export_range(0.0, 1000.0) var knockback_force: float = 240.0
## Seconds it crouches before each jump.
@export_range(0.0, 0.5) var jump_windup: float = 0.08
## Colour of the eyes, the glow, the markings and the route line.
@export var accent: Color = Color(0.36, 1.0, 0.62):
	set(value):
		accent = value
		if is_node_ready():
			rig.apply_accent(value)
			route_line.queue_redraw()

static var _budget_frame := -1
static var _budget_used := 0

var home := Vector2.ZERO
var facing := 1
var lunge_direction := 1
var pack_eta := INF
var pack_eta_frame := 0
var pack_rank := 0
var pack_goal := Pathfinder.NO_CELL
var plan_count := 0
var plan_usec := 0
var plan_worst_usec := 0
var tick_usec := 0
var catches := 0
var alerted := false

var _has_home := false
var _tick_started := 0
var _lunge_key := Vector4.INF
var _lunge_safe := false
var _lunge_launch := Vector2.ZERO
var _wake_in := -1.0
var _radius := 7.0

@onready var rig: HoundRig = $Rig
@onready var route_line: HoundRouteLine = $RouteLine
@onready var effects: HoundEffects = $Effects
@onready var hunt: HoundHunt = $FSM/state_hunt


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	var collision := get_node("CollisionShape2D") as CollisionShape2D
	var circle := collision.shape as CircleShape2D
	if circle != null:
		_radius = circle.radius * absf(collision.scale.y)
	rig.setup(self, _radius)
	rig.apply_accent(accent)
	route_line.setup(self)
	effects.setup(self)
	var late := LateTick.new()
	late.hound = self
	add_child(late)


func _physics_process(delta: float) -> void:
	_tick_started = Time.get_ticks_usec()
	if not _has_home:
		home = global_position
		_has_home = true
	if _wake_in > 0.0:
		_wake_in = maxf(_wake_in - delta, 0.0)
	if _gravity_enabled:
		apply_gravity(delta)
	move_and_slide()
	_update_facing()


func _late_physics(delta: float) -> void:
	rig.step(delta)
	effects.step(delta)
	route_line.refresh()
	tick_usec = Time.get_ticks_usec() - _tick_started


func _draw() -> void:
	pass


func radius() -> float:
	return _radius


func state_name() -> StringName:
	return fsm.current_state.state_name if fsm != null and fsm.current_state != null else &""


func is_asleep() -> bool:
	return state_name() == &"SLEEP"


func is_hunting() -> bool:
	return state_name() == &"HUNT"


func stagger(push: Vector2) -> void:
	velocity = push
	fsm.change_state(fsm.get_node("state_recover"))


func wake() -> void:
	wake_after(0.0)


func wake_after(delay: float) -> void:
	if not is_asleep():
		return
	if _wake_in < 0.0 or delay < _wake_in:
		_wake_in = maxf(delay, 0.0)
		alerted = delay > 0.0


func wants_to_wake() -> bool:
	if _path_finder == null or _player == null:
		return false
	if _wake_in == 0.0:
		return true
	var player := target()
	return player != null and wake_range > 0.0 \
			and global_position.distance_to(player.global_position) <= wake_range


func alert_pack() -> void:
	_wake_in = -1.0
	for mate in pack_mates(true):
		mate.wake_after(WAKE_RIPPLE_BASE + global_position.distance_to(mate.global_position) / WAKE_RIPPLE_SPEED)


func pack_mates(sleeping := false) -> Array[Hound]:
	var mates: Array[Hound] = []
	if pack == &"" or not is_inside_tree():
		return mates
	for node in get_tree().get_nodes_in_group(GROUP):
		var mate := node as Hound
		if mate == null or mate == self or mate.pack != pack or mate.is_queued_for_deletion():
			continue
		if mate.is_asleep() == sleeping:
			mates.append(mate)
	return mates


func comes_before(other: Hound) -> bool:
	if not is_equal_approx(home.x, other.home.x):
		return home.x < other.home.x
	if not is_equal_approx(home.y, other.home.y):
		return home.y < other.home.y
	return get_instance_id() < other.get_instance_id()


func target() -> Player:
	if _player == null or not is_instance_valid(_player) or _player.is_dead or not _player.is_inside_tree():
		return null
	return _player


func player_on_floor(player: Player) -> bool:
	return player.is_on_floor()


func player_hanging(player: Player) -> bool:
	if bool(player.get("is_attached_to_rope")):
		return true
	var state: FSMState = player.fsm.current_state if player.fsm != null else null
	return state != null and String(state.state_name) in ["GRAPPLING", "SWINGING"]


func player_body(player: Player) -> Rect2:
	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return Rect2(player.global_position + Vector2(-7.0, -28.0), Vector2(14.0, 31.0))
	var rect := collision.shape.get_rect()
	return collision.global_transform * rect


func predicted_player_spot() -> Vector2:
	var player := target()
	if player == null:
		return global_position
	var at := player.global_position
	if player_on_floor(player) or player_hanging(player) or _path_finder == null:
		return at
	var graph := _path_finder.graph_for(get_movement_profile())
	if graph == null:
		return at
	var tiles := graph.snapshot
	var map := _path_finder.tile_map
	var body := player_body(player)
	var feet := body.end.y - at.y
	var head := body.position.y - at.y
	var half := body.size.x * 0.5 - 1.0
	var predicted_velocity := player.velocity
	var gravity := player.get_gravity().y
	var data = player.get("movement_data")
	if data != null:
		gravity *= data.gravity_scale
	var dt := 1.0 / Engine.physics_ticks_per_second
	for tick in PREDICT_TICKS:
		predicted_velocity.y += gravity * dt
		var next := at + predicted_velocity * dt
		if predicted_velocity.x != 0.0:
			var side := signf(predicted_velocity.x) * (half + 1.0)
			if _blocked(tiles, map, Vector2(next.x + side, next.y + feet - 2.0)) \
					or _blocked(tiles, map, Vector2(next.x + side, next.y + head + 2.0)):
				next.x = at.x
				predicted_velocity.x = 0.0
		if predicted_velocity.y < 0.0 and (_blocked(tiles, map, Vector2(next.x - half, next.y + head)) \
				or _blocked(tiles, map, Vector2(next.x + half, next.y + head))):
			next.y = at.y
			predicted_velocity.y = 0.0
		if predicted_velocity.y > 0.0:
			for side in [-half, half]:
				var below := Vector2(next.x + side, next.y + feet)
				if _blocked(tiles, map, below) and not _blocked(tiles, map, Vector2(at.x + side, at.y + feet)):
					var cell := map.local_to_map(map.to_local(below))
					var top := map.to_global(map.map_to_local(cell)).y - map.tile_set.tile_size.y * 0.5
					return Vector2(next.x, top - feet)
		at = next
	return at


func _blocked(tiles: TileSnapshot, map: TileMapLayer, point: Vector2) -> bool:
	return tiles.is_blocked(map.local_to_map(map.to_local(point)))


func can_lunge() -> bool:
	if lunge_range <= 0.0 or not is_on_floor():
		return false
	var player := target()
	if player == null:
		return false
	var dx := player.global_position.x - global_position.x
	var direction := 1 if dx > 0.0 else -1
	var launch := aim_lunge(player, direction)
	if not launch.is_finite():
		return false
	var rise := (global_position.y + _radius) - player_body(player).end.y
	if rise > LUNGE_ABOVE or rise < -LUNGE_BELOW:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -4.0),
			player_body(player).get_center(), WORLD_MASK)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return false
	return lunge_lands(launch, player)


func lunge_ticks() -> int:
	return roundi(LUNGE_TIME * Engine.physics_ticks_per_second)


func aim_lunge(player: Player, direction: int) -> Vector2:
	var along := (player.global_position.x - global_position.x) * direction
	var drift := player.velocity.x * direction
	var aim := along + drift * (lunge_warning + LUNGE_MIN_FLIGHT)
	if aim > lunge_speed * LUNGE_MIN_FLIGHT:
		if drift >= lunge_speed * 0.9:
			return Vector2.INF
		aim = (along + drift * lunge_warning) / (1.0 - drift / lunge_speed)
	if aim > lunge_range:
		return Vector2.INF
	aim = maxf(aim, LUNGE_MIN_AIM)
	var flight := maxf(aim / lunge_speed, LUNGE_MIN_FLIGHT)
	return Vector2(direction * aim / flight, -get_movement_profile().gravity * flight * 0.5)


func lock_lunge(player: Player) -> void:
	var launch := aim_lunge(player, lunge_direction) if player != null else Vector2.INF
	if not launch.is_finite():
		launch = Vector2(lunge_direction * lunge_speed, -get_movement_profile().gravity * LUNGE_MIN_FLIGHT * 0.5)
	_lunge_launch = launch


func lunge_lands(launch: Vector2, player: Player) -> bool:
	var key := Vector4(global_position.x, global_position.y, launch.x, launch.y)
	if key == _lunge_key:
		return _lunge_safe
	_lunge_key = key
	_lunge_safe = _lunge_flight_lands(launch, player_body(player))
	return _lunge_safe


func _lunge_flight_lands(launch: Vector2, body: Rect2) -> bool:
	if _path_finder == null:
		return true
	var profile := get_movement_profile()
	var graph := _path_finder.graph_for(profile)
	if graph == null:
		return true
	var map := _path_finder.tile_map
	var flight := JumpTrajectory.simulate(profile, launch, 8.0, lunge_ticks())
	var ahead := Vector2(signf(launch.x) * _radius, 0.0)
	var above := Vector2(0.0, -_radius - 1.0)
	var below := Vector2(0.0, _radius + 1.0)
	var points := flight.positions
	for i in range(1, points.size()):
		var point := global_position + points[i]
		if _blocked(graph.snapshot, map, point + above):
			return false
		if _circle_hits(point, _radius, body) or _blocked(graph.snapshot, map, point + ahead):
			return true
		if points[i].y > points[i - 1].y and _blocked(graph.snapshot, map, point + below):
			return true
	return false


func lunge_velocity() -> Vector2:
	return _lunge_launch


func touches_player(player: Player) -> bool:
	var body := player_body(player)
	var jaw := global_position + Vector2(JAW_REACH.x * lunge_direction, JAW_REACH.y)
	return _circle_hits(global_position, _radius, body) or _circle_hits(jaw, JAW_RADIUS, body)


static func _circle_hits(center: Vector2, circle_radius: float, rect: Rect2) -> bool:
	var closest := center.clamp(rect.position, rect.end)
	return center.distance_squared_to(closest) <= circle_radius * circle_radius


func catch_player(player: Player) -> void:
	catches += 1
	caught_player.emit()
	var camera := player.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(3.0, 0.2)
	if lethal:
		player.die()
	else:
		player.knockback(Vector2(lunge_direction, -0.6), knockback_force, true)


static func claim_plan_slot() -> bool:
	var frame := Engine.get_physics_frames()
	if frame != _budget_frame:
		_budget_frame = frame
		_budget_used = 0
	if _budget_used >= PLANS_PER_TICK:
		return false
	_budget_used += 1
	return true


func _update_facing() -> void:
	var state := state_name()
	if state == &"CROUCH" or state == &"LUNGE":
		facing = lunge_direction
		return
	if absf(velocity.x) > 1.0:
		facing = 1 if velocity.x > 0.0 else -1
		return
	if state == &"SLEEP":
		return
	var player := target()
	if player != null and absf(player.global_position.x - global_position.x) > 6.0:
		facing = 1 if player.global_position.x > global_position.x else -1


class LateTick extends Node:
	var hound: Hound

	func _physics_process(delta: float) -> void:
		hound._late_physics(delta)
