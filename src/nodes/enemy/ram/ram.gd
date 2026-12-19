class_name Ram
extends Enemy

signal charge_started(direction: int)
signal hit_wall
signal smashed_block(block: CrackedBlock)
signal died

const GROUP := &"rams"
const BACK_HEIGHT := 40.0
const HALF_WIDTH := 17.0
const HEAD_REACH := 9.0
const HEAD_DEPTH := 14.0
const HIT_SPEED := 150.0
const RIDER_TOLERANCE := 4.0
const PLAYER_FEET := 3.0
const EDGE_DEPTH := 20.0
const EDGE_OVERHANG := 3.0
const SKID_DECEL := 2000.0
const SHAKE_RANGE := 320.0
const HOME_SLACK := 24.0
const FALL_LIMIT := 4000.0

@export_range(0.0, 400.0) var patrol_distance: float = 0.0
@export_range(-1, 1, 2) var start_facing: int = 1
@export_range(32.0, 800.0) var sight_range: float = 224.0
@export var sees_behind: bool = true:
	set(value):
		sees_behind = value
		if is_node_ready():
			rig.show_blinkers(not value)
@export var one_way: bool = false
@export_range(0.0, 32.0) var level_band: float = 12.0
@export_range(0.2, 2.0) var windup_time: float = 0.6
@export_range(150.0, 800.0) var charge_speed: float = 400.0
@export_range(500.0, 10000.0) var charge_accel: float = 2400.0
@export_range(64.0, 2000.0) var charge_distance: float = 640.0
@export var fly_off: bool = false
@export_range(0, 20) var breaks_blocks: int = 4
@export_range(0.0, 0.9) var block_slowdown: float = 0.15
@export_range(0.5, 10.0) var stun_time: float = 2.5
@export var lethal: bool = false:
	set(value):
		lethal = value
		if is_node_ready():
			rig.apply_look(value)
@export_range(0.0, 1500.0) var knockback_force: float = 420.0
@export var returns_home: bool = true
var home := Vector2.ZERO
var facing := 1
var charge_direction := 1
var brake_x := INF
var hits := 0
var walls := 0
var blocks_smashed := 0
var tick_usec := 0

var _started := false
var _fall_limit := FALL_LIMIT
var _sensors: RamSensors
var _breaker: RamBlockBreaker

@onready var back: AnimatableBody2D = $Back
@onready var back_shape: CollisionShape2D = $Back/CollisionShape2D
@onready var rig: RamRig = $Rig
@onready var effects: RamEffects = $Effects


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	facing = start_facing if start_facing != 0 else 1
	charge_direction = facing
	_sensors = RamSensors.new(self)
	_breaker = RamBlockBreaker.new(self)
	rig.setup(self)
	rig.apply_look(lethal)
	rig.show_blinkers(not sees_behind)
	effects.setup(self)


func _physics_process(delta: float) -> void:
	var started := Time.get_ticks_usec()
	if not _started:
		_start()
	fsm.step(delta)
	if not is_dead():
		if global_position.y > _fall_limit or _sensors.hazard_kills():
			die()
	rig.step(delta)
	effects.step(delta)
	tick_usec = Time.get_ticks_usec() - started


func advance(delta: float) -> void:
	apply_gravity(delta)
	move_and_slide()


func state_name() -> StringName:
	return fsm.current_state.state_name if fsm != null and fsm.current_state != null else &""


func is_charging() -> bool:
	return state_name() == &"CHARGE"


func is_stunned() -> bool:
	return state_name() == &"STUN"


func is_dead() -> bool:
	return state_name() == &"DEAD"


func is_harmful() -> bool:
	return is_charging()


func stagger(_push: Vector2) -> void:
	if not is_dead():
		fsm.change_state_to(fsm.states.STUN)


func die() -> void:
	if is_dead():
		return
	clear_exceptions()
	died.emit()
	fsm.change_state_to(fsm.states.DEAD)


func target() -> Player:
	var player := _player
	if player == null or not is_instance_valid(player):
		player = GameManager.get_player()
	if player == null or player.is_dead or not player.is_inside_tree():
		return null
	return player


func player_body(player: Player) -> Rect2:
	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return Rect2(player.global_position + Vector2(-7.0, -28.0), Vector2(14.0, 31.0))
	return collision.global_transform * collision.shape.get_rect()


func back_top() -> float:
	return global_position.y - BACK_HEIGHT


func carries(player: Player) -> bool:
	if player == null or not player.is_on_floor():
		return false
	var body := player_body(player)
	return absf(body.end.y - back_top()) <= RIDER_TOLERANCE \
			and body.end.x > global_position.x - HALF_WIDTH and body.position.x < global_position.x + HALF_WIDTH


func sees(player: Player) -> bool:
	return _sensors.sees(player)


func sees_target() -> bool:
	return sees(target())


func aim_at(player: Player) -> void:
	if player != null and absf(player.global_position.x - global_position.x) > 1.0:
		charge_direction = 1 if player.global_position.x > global_position.x else -1
	else:
		charge_direction = facing
	facing = charge_direction


func windup_ticks() -> int:
	return maxi(1, roundi(windup_time * Engine.physics_ticks_per_second))


func stun_ticks() -> int:
	return maxi(1, roundi(stun_time * Engine.physics_ticks_per_second))


func stopping_distance(speed: float) -> float:
	return speed * speed / (2.0 * SKID_DECEL)


func floor_at(x: float) -> bool:
	return _sensors.floor_at(x)


func ledge_stop(direction: int, reach: float) -> float:
	return _sensors.ledge_stop(direction, reach)


func wall_ahead(direction: int) -> bool:
	return _sensors.wall_ahead(direction)


func smash_ahead(direction: int, distance: float, columns_left: int, last_column: int) -> Vector2i:
	return _breaker.smash_ahead(direction, distance, columns_left, last_column)


func clear_exceptions() -> void:
	_breaker.clear_exceptions()


func route_crosses_blocks(route: NavRoute) -> bool:
	return _breaker.route_crosses_blocks(route, _path_finder)


func head_zone() -> Rect2:
	var front := global_position.x + charge_direction * (HALF_WIDTH + HEAD_REACH)
	var back_edge := global_position.x + charge_direction * (HALF_WIDTH - HEAD_DEPTH)
	var top := back_top() + RIDER_TOLERANCE
	return Rect2(minf(front, back_edge), top, absf(front - back_edge), global_position.y - 1.0 - top)


func touches_with_head(player: Player) -> bool:
	if player == null or absf(velocity.x) < HIT_SPEED:
		return false
	var body := player_body(player)
	if body.end.y <= back_top() + RIDER_TOLERANCE:
		return false
	return head_zone().intersects(body)


func strike(player: Player) -> void:
	hits += 1
	shake_camera(3.5, 0.25)
	if lethal:
		player.die()
	else:
		player.knockback(Vector2(charge_direction, -0.55), knockback_force, true)


func announce_charge() -> void:
	charge_started.emit(charge_direction)


func crash() -> void:
	walls += 1
	velocity.x = 0.0
	hit_wall.emit()
	shake_camera(4.0, 0.3)


func shake_camera(strength: float, duration: float) -> void:
	var player := target()
	if player == null or player.global_position.distance_to(global_position) > SHAKE_RANGE:
		return
	var camera := player.get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)


func set_back_solid(solid: bool) -> void:
	back_shape.set_deferred("disabled", not solid)


func away_from_home() -> bool:
	return returns_home and absf(global_position.x - home.x) > maxf(HOME_SLACK, patrol_distance) + 1.0


func _start() -> void:
	_started = true
	home = global_position
	var level := _level()
	if level != null:
		_fall_limit = level.respawn_height


func _level() -> LevelManager:
	var node := get_parent()
	while node != null and not node is LevelManager:
		node = node.get_parent()
	return node as LevelManager
