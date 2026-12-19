class_name Ram
extends Enemy

signal charge_started(direction: int)
signal hit_player
signal hit_wall
signal smashed_block(block: CrackedBlock)
signal stunned
signal died

const GROUP := &"rams"
const WORLD_MASK := 1
const HAZARD_MASK := 4
const BACK_HEIGHT := 40.0
const HALF_WIDTH := 17.0
const HEAD_REACH := 9.0
const HEAD_DEPTH := 14.0
const HIT_SPEED := 150.0
const RIDER_TOLERANCE := 4.0
const PLAYER_FEET := 3.0
const PLAYER_CHEST := Vector2(0.0, -14.0)
const SIGHT_EYE := Vector2(0.0, -30.0)
const LANE_HEIGHT := 8.0
const EDGE_DEPTH := 20.0
const EDGE_OVERHANG := 3.0
const SKID_DECEL := 2000.0
const HAZARD_ABOVE := 24.0
const SHAKE_RANGE := 320.0
const HOME_SLACK := 24.0
const FALL_LIMIT := 4000.0

## Pixels to each side of its home it walks back and forth; 0 = it stands still.
@export_range(0.0, 400.0) var patrol_distance: float = 0.0
## The way it faces until it first moves: 1 right, -1 left.
@export_range(-1, 1, 2) var start_facing: int = 1
## It notices the player on its own level within this many pixels to either side.
@export_range(32.0, 800.0) var sight_range: float = 224.0
## Off, it only notices the player ahead of its middle and keeps its facing while it waits.
@export var sees_behind: bool = true:
	set(value):
		sees_behind = value
		if is_node_ready():
			rig.show_blinkers(not value)
## On, it only charges the way it first faced and turns back that way once it is home.
@export var one_way: bool = false
## How many pixels the player's feet may be above or below its own and still count as its level.
@export_range(0.0, 32.0) var level_band: float = 12.0
## Seconds it paws and lowers its head before it charges; always the same.
@export_range(0.2, 2.0) var windup_time: float = 0.6
## Top speed of the charge in px/s.
@export_range(150.0, 800.0) var charge_speed: float = 400.0
## How fast the charge gets up to speed in px/s².
@export_range(500.0, 10000.0) var charge_accel: float = 2400.0
## After this many pixels a charge slows to a stop by itself.
@export_range(64.0, 2000.0) var charge_distance: float = 640.0
## Off, it brakes at a ledge; on, it runs off and falls.
@export var fly_off: bool = false
## Columns of cracked blocks one charge smashes through; the next column stops it like a wall.
@export_range(0, 20) var breaks_blocks: int = 4
## Share of its speed each column of cracked blocks takes.
@export_range(0.0, 0.9) var block_slowdown: float = 0.15
## Seconds it stays dazed after it runs into a wall.
@export_range(0.5, 10.0) var stun_time: float = 2.5
## A charge that connects kills the player; off, it throws them hard.
@export var lethal: bool = false:
	set(value):
		lethal = value
		if is_node_ready():
			rig.apply_look(value)
## How hard a charge throws the player when it is not lethal.
@export_range(0.0, 1500.0) var knockback_force: float = 420.0
## Walks back to its home after a charge.
@export var returns_home: bool = true

var home := Vector2.ZERO
var facing := 1
var charge_direction := 1
var brake_x := INF
var hits := 0
var walls := 0
var blocks_smashed := 0
var tick_usec := 0

var _has_home := false
var _tick_started := 0
var _exceptions: Array[RID] = []
var _hazard_query := PhysicsShapeQueryParameters2D.new()
var _hazard_shape := RectangleShape2D.new()
var _ray := PhysicsRayQueryParameters2D.new()
var _fall_limit := FALL_LIMIT

@onready var back: AnimatableBody2D = $Back
@onready var back_shape: CollisionShape2D = $Back/CollisionShape2D
@onready var rig: RamRig = $Rig
@onready var effects: RamEffects = $Effects


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	facing = start_facing if start_facing != 0 else 1
	charge_direction = facing
	_hazard_shape.size = Vector2(HALF_WIDTH * 2.0 - 4.0, BACK_HEIGHT + HAZARD_ABOVE - 2.0)
	_hazard_query.shape = _hazard_shape
	_hazard_query.collision_mask = HAZARD_MASK
	_hazard_query.collide_with_areas = true
	_hazard_query.collide_with_bodies = false
	_ray.collision_mask = WORLD_MASK
	_ray.hit_from_inside = true
	var level := get_tree().get_first_node_in_group("level_manager")
	if level != null and level.get("respawn_height") != null:
		_fall_limit = float(level.get("respawn_height"))
	rig.setup(self)
	rig.apply_look(lethal)
	rig.show_blinkers(not sees_behind)
	effects.setup(self)
	var late := LateTick.new()
	late.ram = self
	add_child(late)


func _physics_process(delta: float) -> void:
	_tick_started = Time.get_ticks_usec()
	if not _has_home:
		home = global_position
		_has_home = true
	var state := fsm.current_state
	if state != null and state.has_method("move"):
		state.move(delta)
	else:
		apply_gravity(delta)
		move_and_slide()
	if global_position.y > _fall_limit and not is_dead():
		die()
	elif not is_dead():
		_check_hazards()


func _late_physics(delta: float) -> void:
	rig.step(delta)
	effects.step(delta)
	tick_usec = Time.get_ticks_usec() - _tick_started


func _draw() -> void:
	pass


func state_name() -> StringName:
	return fsm.current_state.state_name if fsm != null and fsm.current_state != null else &""


func is_charging() -> bool:
	return state_name() == &"CHARGE"


func is_stunned() -> bool:
	return state_name() == &"STUN"


func stagger(_push: Vector2) -> void:
	if not is_dead():
		fsm.change_state(fsm.get_node("state_stun"))


func is_dead() -> bool:
	return state_name() == &"DEAD"


func is_harmful() -> bool:
	return is_charging()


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


## The player is on its level, within sight range, in plain view and with nothing solid between them along the floor.
func sees(player: Player) -> bool:
	if player == null:
		return false
	var feet := player.global_position.y + PLAYER_FEET
	if absf(feet - global_position.y) > level_band:
		return false
	var dx := player.global_position.x - global_position.x
	if absf(dx) > sight_range:
		return false
	if not sees_behind and dx * facing < 0.0:
		return false
	if one_way and dx * start_facing < 0.0:
		return false
	var space := get_world_2d().direct_space_state
	if _hits_world(space, global_position + SIGHT_EYE, player.global_position + PLAYER_CHEST):
		return false
	if absf(dx) <= HALF_WIDTH:
		return true
	var side := signf(dx)
	var lane_y := global_position.y - LANE_HEIGHT
	return not _hits_world(space, Vector2(global_position.x + side * (HALF_WIDTH - 1.0), lane_y), Vector2(player.global_position.x, lane_y))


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
	var space := get_world_2d().direct_space_state
	return _hits_world(space, Vector2(x, global_position.y - 4.0), Vector2(x, global_position.y + EDGE_DEPTH))


## Where its centre has to stop so the front hooves end at the ledge ahead, or INF when the floor goes on for `reach` px past its front.
func ledge_stop(direction: int, reach: float) -> float:
	var front := global_position.x + direction * HALF_WIDTH
	var lane_y := global_position.y - LANE_HEIGHT
	var space := get_world_2d().direct_space_state
	_ray.from = Vector2(front - direction, lane_y)
	_ray.to = Vector2(front + direction * reach, lane_y)
	var wall := space.intersect_ray(_ray)
	if not wall.is_empty():
		reach = maxf(absf(wall["position"].x - front) - 1.0, 0.0)
	if floor_at(front + direction * reach):
		return INF
	var near := 0.0
	var far := reach
	if not floor_at(front):
		far = 0.0
	for i in 6:
		var mid := (near + far) * 0.5
		if floor_at(front + direction * mid):
			near = mid
		else:
			far = mid
	return front + direction * (near + EDGE_OVERHANG) - direction * HALF_WIDTH


## Breaks the cracked blocks this tick's motion would run into; returns the new columns it went through and the last column.
func smash_ahead(direction: int, distance: float, columns_left: int, last_column: int) -> Vector2i:
	var motion := Vector2(direction * (distance + 1.0), 0.0)
	var columns := 0
	var collision := KinematicCollision2D.new()
	for i in 8:
		if not test_move(global_transform, motion, collision):
			break
		var block := collision.get_collider() as CrackedBlock
		if block == null or not block.breaks_from_dash:
			break
		var column := floori(block.global_position.x / CrackedBlock.SIZE)
		if column != last_column:
			if columns_left - columns <= 0:
				break
			columns += 1
			last_column = column
		block.break_block()
		blocks_smashed += 1
		add_collision_exception_with(block)
		_exceptions.append(block.get_rid())
		smashed_block.emit(block)
	return Vector2i(columns, last_column)


func clear_exceptions() -> void:
	for rid in _exceptions:
		PhysicsServer2D.body_remove_collision_exception(get_rid(), rid)
	_exceptions.clear()


func wall_ahead(direction: int) -> bool:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_angle(up_direction) > floor_max_angle + 0.01 and collision.get_normal().x * direction < -0.3:
			return true
	return false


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
	hit_player.emit()
	shake_camera(3.5, 0.25)
	if lethal:
		player.die()
	else:
		player.knockback(Vector2(charge_direction, -0.55), knockback_force, true)


func announce_charge() -> void:
	charge_started.emit(charge_direction)


func announce_stun() -> void:
	stunned.emit()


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


func die() -> void:
	if is_dead():
		return
	clear_exceptions()
	died.emit()
	fsm.change_state(fsm.get_node("state_dead"))


func set_back_solid(solid: bool) -> void:
	back_shape.set_deferred("disabled", not solid)


func away_from_home() -> bool:
	return returns_home and absf(global_position.x - home.x) > maxf(HOME_SLACK, patrol_distance) + 1.0


func route_crosses_blocks(route: NavRoute) -> bool:
	if route == null or _path_finder == null:
		return false
	var map := _path_finder.tile_map
	var blocked := {}
	for node in get_tree().get_nodes_in_group("cracked_blocks"):
		var block := node as CrackedBlock
		if block != null and not block.is_queued_for_deletion():
			blocked[map.local_to_map(map.to_local(block.global_position))] = true
	if blocked.is_empty():
		return false
	var profile := get_movement_profile()
	for step in route.steps:
		if step.is_flight():
			for point in step.arc(profile):
				if _body_hits_cells(map, point, blocked):
					return true
		else:
			for cell in step.cells:
				if _body_hits_cells(map, _path_finder.standing_position(profile, cell), blocked):
					return true
	return false


func _body_hits_cells(map: TileMapLayer, feet: Vector2, blocked: Dictionary) -> bool:
	for x in [-HALF_WIDTH + 1.0, 0.0, HALF_WIDTH - 1.0]:
		for y in [-2.0, -BACK_HEIGHT * 0.5, -BACK_HEIGHT + 2.0]:
			if blocked.has(map.local_to_map(map.to_local(feet + Vector2(x, y)))):
				return true
	return false


func _hits_world(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> bool:
	_ray.from = from
	_ray.to = to
	return not space.intersect_ray(_ray).is_empty()


func _check_hazards() -> void:
	_hazard_query.transform = Transform2D(0.0, global_position + Vector2(0.0, -(BACK_HEIGHT + HAZARD_ABOVE) * 0.5 - 1.0))
	for hit in get_world_2d().direct_space_state.intersect_shape(_hazard_query, 8):
		var area := hit["collider"] as Area2D
		if area == null:
			continue
		var trap := area.get_parent().get_parent() as Trap
		if trap != null and trap.active and _deadly(trap):
			die()
			return


func _deadly(trap: Trap) -> bool:
	if trap is Stalactite:
		return trap.state == Stalactite.State.FALLING
	if trap is Crusher:
		return trap.state == Crusher.State.SLAM
	return trap is RailSaw or trap is Pendulum


class LateTick extends Node:
	var ram: Ram

	func _physics_process(delta: float) -> void:
		ram._late_physics(delta)
