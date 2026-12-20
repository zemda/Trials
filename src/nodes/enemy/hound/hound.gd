class_name Hound
extends Enemy

const GROUP := &"hounds"
const WORLD_MASK := 1
const PLANS_PER_TICK := 1
const LUNGE_ABOVE := 22.0
const LUNGE_BELOW := 10.0
const JAW_REACH := Vector2(10.0, -3.0)
const JAW_RADIUS := 5.0
const WAKE_RIPPLE_SPEED := 700.0
const WAKE_RIPPLE_BASE := 0.12
const LUNGE_TIME := 1.5
const IMPACT_KEEP := 0.35

@export var pack: StringName = &""
@export_range(0.0, 1000.0) var wake_range: float = 176.0
@export var lethal: bool = true
@export var show_route: bool = true
@export_range(0.0, 160.0) var lunge_range: float = 48.0
@export_range(0.05, 1.0) var lunge_warning: float = 0.25
@export_range(100.0, 600.0) var lunge_speed: float = 220.0
@export_range(0.0, 3.0) var recover_time: float = 0.45
@export_range(0.0, 1000.0) var knockback_force: float = 240.0
@export_range(0.0, 0.5) var jump_windup: float = 0.08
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
var _lunge := HoundLungeSolver.new(self)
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


func late_step(delta: float) -> void:
	rig.step(delta)
	effects.step(delta)
	route_line.refresh()
	tick_usec = Time.get_ticks_usec() - _tick_started


func radius() -> float:
	return _radius


func state_name() -> StringName:
	return fsm.current_state.state_name if fsm != null and fsm.current_state != null else &""


func is_asleep() -> bool:
	return fsm != null and fsm.current_state is HoundSleep


func is_harmful() -> bool:
	return fsm != null and fsm.current_state is HoundLunge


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
	return _lunge.predicted_spot()


func aim_lunge(player: Player, direction: int) -> Vector2:
	return _lunge.aim_for(player, direction)


func lock_lunge(player: Player) -> void:
	_lunge.lock(player)


func lunge_lands(launch: Vector2, player: Player) -> bool:
	return _lunge.lands(launch, player)


func can_lunge() -> bool:
	if lunge_range <= 0.0 or not is_on_floor():
		return false
	var player := target()
	if player == null:
		return false
	var dx := player.global_position.x - global_position.x
	var direction := 1 if dx > 0.0 else -1
	var launch := _lunge.aim_for(player, direction)
	if not launch.is_finite():
		return false
	var rise := (global_position.y + _radius) - player_body(player).end.y
	if rise > LUNGE_ABOVE or rise < -LUNGE_BELOW:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -4.0),
			player_body(player).get_center(), WORLD_MASK)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return false
	return _lunge.lands(launch, player)


func lunge_ticks() -> int:
	return roundi(LUNGE_TIME * Engine.physics_ticks_per_second)



func lunge_velocity() -> Vector2:
	return _lunge.locked()


func touches_player(player: Player) -> bool:
	var body := player_body(player)
	var jaw := global_position + Vector2(JAW_REACH.x * lunge_direction, JAW_REACH.y)
	return circle_hits(global_position, _radius, body) or circle_hits(jaw, JAW_RADIUS, body)


static func circle_hits(center: Vector2, circle_radius: float, rect: Rect2) -> bool:
	var closest := center.clamp(rect.position, rect.end)
	return center.distance_squared_to(closest) <= circle_radius * circle_radius


func catch_player(player: Player) -> void:
	catches += 1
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


func path_finder() -> Pathfinder:
	return _path_finder


func _update_facing() -> void:
	var current := fsm.current_state
	if current is HoundCrouch or current is HoundLunge:
		facing = lunge_direction
		return
	if absf(velocity.x) > 1.0:
		facing = 1 if velocity.x > 0.0 else -1
		return
	if current is HoundSleep:
		return
	var player := target()
	if player != null and absf(player.global_position.x - global_position.x) > 6.0:
		facing = 1 if player.global_position.x > global_position.x else -1

