class_name GrapplingHook
extends Node2D

signal thrown
signal bit(at: Vector2, target: Node2D)
## normal is zero when the rope was too short
signal missed(at: Vector2, normal: Vector2)
signal released

class Hold:
	var holder: Node2D = null
	var offset := Vector2.ZERO
	var riding := false
	var pulling := false
	var carry_velocity := Vector2.ZERO
	var kick_blocked := false


const HOOKABLE := &"Hookable"
const PULLABLE := &"hook_pullable"
const RIDE := &"ride_hook"
# hits this close to a ray end are the ray's own surface, not an obstruction
const HOOK_SURFACE_REACH := 12.0
# sideways swing kept per tick on a ride hook so the rider hangs under it instead of circling
const RIDE_SWING_KEEP := 0.8
const REEL_SPEED := 400.0
const REEL_ACCEL := 0.9
const KICK_SPEED := 100.0
const SWING_FORCE := 70.0
const MAX_VELOCITY := Vector2(200, 200)

@export var anchor_scene: PackedScene
## What the rope wraps around and what the hook settles on
@export_flags_2d_physics var wrap_mask: int = 1

var hooked: bool:
	get:
		return _hold != null

var _player: CharacterBody2D
var _anchor: GrappleAnchor = null
var _hold: Hold = null
var _bends: RopeBends
var _hook_position := Vector2.ZERO
var _pivot := Vector2.ZERO
var _rope_points := PackedVector2Array()

@onready var fsm: FSM = $States
@onready var _line: HookLine = $HookLine


func _ready() -> void:
	_player = get_parent() as CharacterBody2D
	_player.player_death.connect(_on_player_death)
	_bends = RopeBends.new(wrap_mask)
	_line.held_path = get_rope_points
	fsm.set_host(self)


func _exit_tree() -> void:
	_line.clear()
	cleanup_current_hook()


## the one point the marker lights and the shot flies at
func aim_point() -> Vector2:
	return (_player as Player).camera.mouse_world()


func _physics_process(_delta: float) -> void:
	if not hooked:
		return
	if get_anchor() == null:
		cleanup_current_hook()
		return
	update_rope()


func is_hooked() -> bool:
	return hooked


func is_pulling() -> bool:
	return hooked and _hold.pulling


func stop_pulling() -> void:
	_hold.pulling = false


func can_grapple() -> bool:
	return _player.can_grapple()


func get_anchor() -> GrappleAnchor:
	return _anchor if is_instance_valid(_anchor) else null


func bite_offset() -> Vector2:
	return _hold.offset if hooked else Vector2.ZERO


func carry_velocity() -> Vector2:
	return _hold.carry_velocity if get_anchor() != null and hooked else Vector2.ZERO


func pivot() -> Vector2:
	return _pivot


func get_rope_points() -> PackedVector2Array:
	return _rope_points


## fists says where they hold it part of the way through a tick, or INF
func end_line_at(fists: Callable) -> void:
	_line.fists = fists


func get_bend_count() -> int:
	return _bends.points().size()


func pull_point() -> Vector2:
	var corners := _bends.points()
	return corners[0] if not corners.is_empty() else global_position


func create_hook(start_pos: Vector2, target_pos: Vector2) -> void:
	var anchor: GrappleAnchor = anchor_scene.instantiate()
	get_tree().root.add_child(anchor)
	_take(anchor)
	anchor.shoot(start_pos, target_pos)
	thrown.emit()
	_line.shot(anchor, anchor.get_direction())


func hang_on(anchor: GrappleAnchor, target: Node2D = null) -> void:
	_take(anchor)
	_on_anchor_bit(anchor.global_position, target)


func let_go() -> void:
	if hooked and not _player.is_dead:
		_player.velocity += _hold.carry_velocity
	cleanup_current_hook()


func cleanup_current_hook() -> void:
	var anchor := get_anchor()
	if anchor != null:
		_line.retract()
		anchor.hit_hookable.disconnect(_on_anchor_bit)
		anchor.failed.disconnect(cleanup_current_hook)
		anchor.missed.disconnect(_line.missed)
		anchor.missed.disconnect(missed.emit)
		anchor.carried.disconnect(_on_anchor_carried)
		anchor.queue_free()
	else:
		_line.anchor_lost()
	var hold := _hold
	if hold != null:
		released.emit()
	_hold = null
	_anchor = null
	_rope_points = PackedVector2Array()
	_bends.clear()
	if hold != null and is_instance_valid(hold.holder) and hold.holder.has_method("hook_released"):
		hold.holder.hook_released(self)


func update_rope() -> void:
	_hook_position = _anchor.global_position + _hold.offset
	_bends.update(get_world_2d().direct_space_state, _hook_position, global_position, global_position, INF)
	_pivot = _bends.pivot(_hook_position)
	var points := PackedVector2Array([global_position])
	var corners := _bends.points()
	for i in range(corners.size() - 1, -1, -1):
		points.append(corners[i])
	points.append(_hook_position)
	_rope_points = points


func swing(delta: float) -> void:
	var to_center := _pivot - _player.global_position
	var distance := to_center.length()
	if distance < 1.0:
		_player.velocity = Vector2.ZERO
		return

	var dir := to_center / distance
	var radial_vel := _player.velocity.dot(dir)
	var tangential_vel := _player.velocity - dir * radial_vel
	if _hold.riding:
		tangential_vel *= RIDE_SWING_KEEP

	# the rope mirrored, not its tangent: the part along the rope is the swing's weight
	var mirrored := Vector2(dir.x, -dir.y)
	var kicked := false
	if tangential_vel != Vector2.ZERO:
		_hold.kick_blocked = false
	elif not _hold.kick_blocked and not _hold.riding:
		tangential_vel = mirrored * KICK_SPEED
		kicked = true
	var input_axis := Input.get_axis("move_left", "move_right")
	if input_axis == 0.0:
		input_axis = signf(dir.x)
	tangential_vel += mirrored * input_axis * SWING_FORCE * delta
	var radial_accel := (REEL_SPEED - radial_vel) * REEL_ACCEL * delta
	_player.velocity = dir * radial_vel + tangential_vel + dir * radial_accel
	_player.velocity += WindZone.wind_at(_player.global_position) * delta
	_player.velocity = _player.velocity.clamp(-MAX_VELOCITY, MAX_VELOCITY)
	var position_before := _player.global_position
	_player.move_and_slide()
	if kicked:
		# a kick that terrain stops would repeat every tick, the reel alone moves the player then
		_hold.kick_blocked = _player.global_position.distance_to(position_before) < KICK_SPEED * delta * 0.1


func stand_and_pull(delta: float) -> void:
	_player.velocity.x = move_toward(_player.velocity.x, 0.0, _player.movement_data.friction * delta)
	_player.velocity += _player.get_gravity() * delta * _player.movement_data.gravity_scale
	var side := signf(_hook_position.x - _player.global_position.x)
	if side != 0.0:
		_player.update_sprite_flip(side)
	_player.move_and_slide()


func _take(anchor: GrappleAnchor) -> void:
	if get_anchor() != null:
		cleanup_current_hook()
	_anchor = anchor
	anchor.hit_hookable.connect(_on_anchor_bit)
	anchor.failed.connect(cleanup_current_hook)
	anchor.missed.connect(_line.missed)
	anchor.missed.connect(missed.emit)
	anchor.carried.connect(_on_anchor_carried)


func _on_anchor_bit(_at: Vector2, target: Node2D) -> void:
	_hold = Hold.new()
	_line.attached()
	_hold.offset = _surface_offset(_anchor.global_position)
	_hook_position = _anchor.global_position + _hold.offset
	_pivot = _hook_position
	_hold.riding = target != null and target.is_in_group(RIDE)
	if target != null and target.has_method("hook_attached"):
		_hold.holder = target
		_hold.pulling = target.is_in_group(PULLABLE) and _player.is_on_floor()
		target.hook_attached(self)
	bit.emit(_hook_position, target)


# the anchor can stop a few px inside the surface, the first surface met from the hand is where the rope ends
func _surface_offset(anchor_pos: Vector2) -> Vector2:
	var direction := (anchor_pos - global_position).normalized()
	var hit := TileCorners.cast(get_world_2d().direct_space_state, wrap_mask, global_position, anchor_pos + direction * HOOK_SURFACE_REACH)
	if hit.is_empty():
		return Vector2.ZERO
	var offset := (hit.position as Vector2) - anchor_pos
	return offset if offset.length() <= HOOK_SURFACE_REACH else Vector2.ZERO


func _on_anchor_carried(motion: Vector2) -> void:
	if not hooked:
		return
	if motion == Vector2.ZERO or _hold.pulling:
		_hold.carry_velocity = Vector2.ZERO
		return
	var hit := _player.move_and_collide(motion)
	if hit:
		_player.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	_hold.carry_velocity = motion * Engine.physics_ticks_per_second


func _on_player_death() -> void:
	cleanup_current_hook()
	_line.clear()
	fsm.change_state_to_default()
