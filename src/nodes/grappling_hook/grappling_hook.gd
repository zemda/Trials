extends Node2D

@export var anchor_scene: PackedScene


@onready var fsm: FSM = $States
@onready var hook_target_ray: RayCast2D = $TargetRay
@onready var _line: HookLine = $HookLine

const MAX_BEND_CHANGES_PER_FRAME := 8
const MAX_CHAIN_LENGTH := 6
## Hits closer than this to a ray end are the ray's own surface, not an obstruction.
const HOOK_SURFACE_REACH := 12.0
## Ticks off the floor after which a pull from the ground becomes a hang from the pulled thing.
const PULL_FLOOR_GRACE := 6
## Share of the sideways swing kept each tick on a ride hook, so the rider hangs under it instead of circling it.
const RIDE_SWING_KEEP := 0.8

var _bends: Array[Vector2] = []
var _bend_windings: Array[int] = []
var _hook_offset := Vector2.ZERO
var _hook_position: Vector2
var _anchor
var hooked: bool = false
var _parent: CharacterBody2D
var _current_anchor = null

var _rope_points: Array = []
var _origin_before_tick := Vector2.ZERO
var _swing_kick_blocked := false
var _carry_velocity := Vector2.ZERO
var _holder: Node2D = null
var _pulling := false
var _off_floor_ticks := 0
var _riding := false


func _ready() -> void:
	fsm.set_host(self)
	_parent = get_parent()
	_parent.player_death.connect(_on_player_death)
	get_tree().physics_frame.connect(_remember_origin)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
		_remember_origin()
		if is_node_ready():
			_line.drop_leftovers()


func _remember_origin() -> void:
	_origin_before_tick = global_position


func _physics_process(_delta: float) -> void:
	if hooked and is_instance_valid(_current_anchor):
		_create_rope()


func _on_player_death() -> void:
	cleanup_current_hook()
	_line.clear()
	fsm.change_state_to_default()


func get_rope_points() -> PackedVector2Array:
	return PackedVector2Array(_rope_points)


func get_bend_count() -> int:
	return _bends.size()


func _create_rope() -> void:
	_hook_position = _current_anchor.global_position + _hook_offset
	_update_bends()
	_anchor = _bends[-1] if not _bends.is_empty() else _hook_position

	var points: Array = [global_position]
	for i in range(_bends.size() - 1, -1, -1):
		points.append(_bends[i])
	points.append(_hook_position)
	_rope_points = points
	queue_redraw()


func _update_bends() -> void:
	for i in MAX_BEND_CHANGES_PER_FRAME:
		if not (_try_unwrap() or _try_wrap()):
			return


func _previous_point(bend_index: int) -> Vector2:
	return _bends[bend_index - 1] if bend_index > 0 else _hook_position


func _winding(previous: Vector2, corner: Vector2, player_pos: Vector2) -> int:
	return signi(int(signf((corner - previous).cross(player_pos - corner))))


func _try_unwrap() -> bool:
	if _bends.is_empty():
		return false
	var last := _bends.size() - 1
	var previous := _previous_point(last)
	var winding := _winding(previous, _bends[last], global_position)
	if winding == 0 or winding == _bend_windings[last]:
		return false
	if _segment_blocked(global_position, previous):
		return false
	_bends.remove_at(last)
	_bend_windings.remove_at(last)
	return true


func _try_wrap() -> bool:
	var target := _bends[-1] if not _bends.is_empty() else _hook_position
	var chain: Array[Vector2] = []
	var from := global_position
	for i in MAX_CHAIN_LENGTH:
		var hit := _cast(from, target)
		if hit.is_empty():
			break
		var hit_point: Vector2 = hit.position
		if hit_point.distance_to(target) < TileCorners.MIN_WRAP_DISTANCE or hit_point.distance_to(from) < TileCorners.MIN_WRAP_DISTANCE:
			break
		var collider: Object = hit.collider
		if not (collider is Node and (collider as Node).is_in_group("Wrappable")):
			break
		var corner := hit_point + (hit.normal as Vector2) * TileCorners.CORNER_PUSH
		if collider is TileMapLayer:
			var found := _find_tile_corner(collider as TileMapLayer, hit, from, target)
			if not found.is_empty():
				corner = found.position
		if corner.distance_to(target) < 1.0 or corner.distance_to(from) < 1.0:
			break
		chain.append(corner)
		from = corner
	if chain.is_empty():
		return false

	for i in range(chain.size() - 1, -1, -1):
		var previous := target if i == chain.size() - 1 else chain[i + 1]
		var next := global_position if i == 0 else chain[i - 1]
		var winding := _winding(previous, chain[i], next)
		_bends.append(chain[i])
		_bend_windings.append(winding if winding != 0 else 1)
	return true


func _cast(from: Vector2, to: Vector2) -> Dictionary:
	return TileCorners.cast(get_world_2d().direct_space_state, hook_target_ray.collision_mask, from, to)


func _segment_blocked(from: Vector2, to: Vector2) -> bool:
	return TileCorners.segment_blocked(get_world_2d().direct_space_state, hook_target_ray.collision_mask, from, to)


func _find_tile_corner(layer: TileMapLayer, hit: Dictionary, from: Vector2, to: Vector2) -> Dictionary:
	return TileCorners.find(get_world_2d().direct_space_state, hook_target_ray.collision_mask, layer, hit, from, to)


func apply_grapple_physics(delta: float) -> void:
	const DESIRED_RADIAL_SPEED = 400
	const RADIAL_ACCEL_FACTOR = 0.9
	const INITIAL_SWING_SPEED = 100
	const SWING_FORCE_MULTIPLIER = 70
	const MAX_VELOCITY = Vector2(200, 200)

	if not is_instance_valid(_current_anchor):
		cleanup_current_hook()
		return
	if _pulling:
		_off_floor_ticks = 0 if _parent.is_on_floor() else _off_floor_ticks + 1
		_pulling = _off_floor_ticks <= PULL_FLOOR_GRACE
		if _pulling:
			_stand_and_pull(delta)
			return
	var to_center = _anchor - _parent.global_position
	var distance = to_center.length()
	if distance < 1:
		_parent.velocity = Vector2.ZERO
		return

	var dir = to_center / distance
	var radial_vel = _parent.velocity.dot(dir)
	var tangential_vel = _parent.velocity - dir * radial_vel
	if _riding:
		tangential_vel *= RIDE_SWING_KEEP

	var kicked := false
	if tangential_vel != Vector2.ZERO:
		_swing_kick_blocked = false
	elif not _swing_kick_blocked and not _riding:
		tangential_vel = Vector2(dir.x, -dir.y) * INITIAL_SWING_SPEED
		kicked = true
	var input_axis = Input.get_axis("move_left", "move_right")
	if input_axis == 0:
		input_axis = sign(dir.x)
	tangential_vel += Vector2(dir.x, -dir.y) * input_axis * SWING_FORCE_MULTIPLIER * delta
	var radial_accel = (DESIRED_RADIAL_SPEED - radial_vel) * RADIAL_ACCEL_FACTOR * delta
	_parent.velocity = dir * radial_vel + tangential_vel + dir * radial_accel
	_parent.velocity += WindZone.wind_at(_parent.global_position) * delta
	_parent.velocity = _parent.velocity.clamp(-MAX_VELOCITY,MAX_VELOCITY)
	var position_before: Vector2 = _parent.global_position
	_parent.move_and_slide()
	if kicked:
		# A kick that terrain stops would repeat every tick; let the pull alone move the player instead.
		_swing_kick_blocked = _parent.global_position.distance_to(position_before) < INITIAL_SWING_SPEED * delta * 0.1


func _stand_and_pull(delta: float) -> void:
	_parent.velocity.x = move_toward(_parent.velocity.x, 0.0, _parent.movement_data.friction * delta)
	_parent.velocity += _parent.get_gravity() * delta * _parent.movement_data.gravity_scale
	var side := signf(_hook_position.x - _parent.global_position.x)
	if side != 0.0:
		_parent.update_sprite_flip(side)
	_parent.move_and_slide()


## True while the player stands and reels in what the hook bit, instead of being pulled to it.
func is_pulling() -> bool:
	return hooked and _pulling


## Where the rope leaves what the hook bit: the first corner it wraps, or the hand.
func pull_point() -> Vector2:
	return _bends[0] if not _bends.is_empty() else global_position


func _on_anchor_carried(motion: Vector2) -> void:
	if motion == Vector2.ZERO or not hooked or _pulling:
		_carry_velocity = Vector2.ZERO
		return
	var hit := _parent.move_and_collide(motion)
	if hit:
		_parent.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	_carry_velocity = motion * Engine.physics_ticks_per_second


## A release by the player keeps the speed of a moving point it rode.
func let_go() -> void:
	if hooked and not _parent.is_dead:
		_parent.velocity += _carry_velocity
	cleanup_current_hook()


func create_hook(start_pos: Vector2, target_pos: Vector2) -> void:	
	_current_anchor = anchor_scene.instantiate()
	
	var root_node = get_tree().get_root()
	root_node.add_child(_current_anchor)
	
	var aim_direction = (target_pos - start_pos).normalized()
	hook_target_ray.target_position = aim_direction * 500
	hook_target_ray.force_raycast_update()
	
	var final_target_pos
	if hook_target_ray.is_colliding():
		final_target_pos = hook_target_ray.get_collision_point()
	else:
		final_target_pos = start_pos + aim_direction * 500
	
	_current_anchor.hit_hookable.connect(_on_hit_hookable)
	_current_anchor.failed.connect(_on_hook_failed)
	_current_anchor.missed.connect(_line.missed)
	_current_anchor.carried.connect(_on_anchor_carried)
	
	_current_anchor.shoot(start_pos, final_target_pos)
	_line.shot(_current_anchor, _current_anchor.get_direction())


func _on_hit_hookable(_position: Vector2, collider: Node2D) -> void:
	hooked = true
	_line.attached()
	_hook_offset = _surface_offset(_current_anchor.global_position)
	_hook_position = _current_anchor.global_position + _hook_offset
	_anchor = _hook_position
	_riding = collider != null and collider.is_in_group("ride_hook")
	if collider != null and collider.has_method("hook_attached"):
		_holder = collider
		_pulling = collider.is_in_group("hook_pullable") and _parent.is_on_floor()
		_off_floor_ticks = 0
		_holder.hook_attached(self)


# The anchor can stop a few px inside the surface; the first surface met from the player is where the rope really ends.
func _surface_offset(anchor_pos: Vector2) -> Vector2:
	var direction := (anchor_pos - global_position).normalized()
	var hit := _cast(global_position, anchor_pos + direction * HOOK_SURFACE_REACH)
	if hit.is_empty():
		return Vector2.ZERO
	var offset := (hit.position as Vector2) - anchor_pos
	return offset if offset.length() <= HOOK_SURFACE_REACH else Vector2.ZERO


func _on_hook_failed() -> void:
	_current_anchor = null


func cleanup_current_hook() -> void:
	if is_instance_valid(_current_anchor):
		_line.retract()
	else:
		_line.anchor_lost()
	if _current_anchor:
		if is_instance_valid(_current_anchor):
			if _current_anchor.hit_hookable.is_connected(_on_hit_hookable):
				_current_anchor.hit_hookable.disconnect(_on_hit_hookable)
			if _current_anchor.failed.is_connected(_on_hook_failed):
				_current_anchor.failed.disconnect(_on_hook_failed)
			if _current_anchor.missed.is_connected(_line.missed):
				_current_anchor.missed.disconnect(_line.missed)
			if _current_anchor.carried.is_connected(_on_anchor_carried):
				_current_anchor.carried.disconnect(_on_anchor_carried)
			
			_current_anchor.queue_free()
		
	var holder := _holder
	_holder = null
	_pulling = false
	_riding = false
	_carry_velocity = Vector2.ZERO
	if is_instance_valid(holder):
		holder.hook_released(self)
	_current_anchor = null
	_rope_points.clear()
	_bends.clear()
	_bend_windings.clear()
	_hook_offset = Vector2.ZERO
	_anchor = null
	_swing_kick_blocked = false
	hooked = false


func is_hooked() -> bool:
	return hooked
