class_name Stalactite
extends Trap

enum State { HANGING, WARNING, FALLING, BROKEN, GROWING }

const SPRITE_SIZE: Vector2 = Vector2(16.0, 32.0)
const GROW_TICKS: int = 30
const WIND_WEIGHT: float = 0.6
const SOLID_MASK: int = 1 | 1024
const TRIGGER_CLEARANCE: float = 8.0

## Half width of the trigger zone to either side of the tip, px.
@export_range(4.0, 200.0) var trigger_width: float = 24.0
## How far below the tip the player is noticed, px.
@export_range(16.0, 800.0) var trigger_depth: float = 240.0
## Shaking time between noticing the player and letting go, s.
@export_range(0.3, 3.0) var warn_time: float = 0.4
## Multiplier of the project gravity while falling.
@export_range(0.5, 3.0) var gravity_scale: float = 1.0
## Terminal speed, px/s.
@export_range(200.0, 2000.0) var max_fall_speed: float = 900.0
## Whether touching the hanging stalactite already kills.
@export var deadly_when_hanging: bool = false
## Seconds until it grows back after breaking. 0 means only after the player dies.
@export_range(0.0, 60.0) var regrow_time: float = 0.0

var state: State = State.HANGING
var fall_ticks: int = 0

var _state_tick: int = 0
var _fall_speed: float = 0.0
var _drift_speed: float = 0.0
var _body: Node2D
var _sprite: Sprite2D
var _dust: CPUParticles2D
var _cast_shape := ConvexPolygonShape2D.new()


func _setup() -> void:
	_body = $Body
	_sprite = $Body/Sprite2D
	_cast_shape.points = PackedVector2Array([Vector2(-6.0, 2.0), Vector2(6.0, 2.0), Vector2(0.0, SPRITE_SIZE.y)])
	_dust = _make_dust(4, 0.55, Vector2(6.0, 24.0), Vector2.DOWN, 40.0, Color(0.75, 0.75, 0.78, 0.9), Vector2(5.0, 1.0))
	_dust.top_level = true
	add_child(_dust)


func state_ticks() -> int:
	return _state_tick


func tip() -> Vector2:
	return _body.global_position + Vector2(0.0, SPRITE_SIZE.y)


func _reset_state() -> void:
	_set_state(State.HANGING)
	_fall_speed = 0.0
	_drift_speed = 0.0
	fall_ticks = 0
	_body.position = Vector2.ZERO
	_body.reset_physics_interpolation()
	_sprite.visible = true


func _on_deactivated() -> void:
	reset()


func _is_lethal() -> bool:
	match state:
		State.FALLING:
			return true
		State.HANGING, State.WARNING:
			return deadly_when_hanging
	return false


func _set_state(next: State) -> void:
	state = next
	_state_tick = 0


func _step() -> void:
	_state_tick += 1
	match state:
		State.HANGING:
			if _sees_player():
				_set_state(State.WARNING)
		State.WARNING:
			if _state_tick % 9 == 1:
				_burst(_dust, global_position + Vector2(0.0, 3.0))
			if _state_tick >= int(round(warn_time * Engine.physics_ticks_per_second)):
				_set_state(State.FALLING)
				_fall_speed = 0.0
				_drift_speed = 0.0
				fall_ticks = 0
		State.FALLING:
			_fall()
		State.BROKEN:
			if regrow_time > 0.0 and _state_tick >= int(round(regrow_time * Engine.physics_ticks_per_second)):
				_set_state(State.GROWING)
				_body.position = Vector2.ZERO
				_body.reset_physics_interpolation()
				_sprite.visible = true
		State.GROWING:
			if _state_tick >= GROW_TICKS:
				_set_state(State.HANGING)


func _apply_pose() -> void:
	if _sprite == null:
		return
	var offset := Vector2.ZERO
	var scale_now := Vector2.ONE
	match state:
		State.WARNING:
			var total := maxf(1.0, warn_time * Engine.physics_ticks_per_second)
			var progress := clampf(float(_state_tick) / total, 0.0, 1.0)
			offset.x = sin(float(_state_tick) * 2.3) * lerpf(0.4, 1.6, progress)
			if float(_state_tick) > total - 3.0:
				offset.y = 1.0
		State.GROWING:
			var t := clampf(float(_state_tick) / GROW_TICKS, 0.0, 1.0)
			var eased := 1.0 + 2.70158 * pow(t - 1.0, 3.0) + 1.70158 * pow(t - 1.0, 2.0)
			scale_now = Vector2(lerpf(0.6, 1.0, t), clampf(eased, 0.0, 1.2))
	_sprite.position = Vector2(-SPRITE_SIZE.x * 0.5, 0.0) + offset
	_sprite.scale = scale_now


func _sees_player() -> bool:
	var chest := _player.global_position + PLAYER_CHEST
	var from := global_position
	if absf(chest.x - from.x) > trigger_width:
		return false
	var below := chest.y - (from.y + SPRITE_SIZE.y)
	if below < -SPRITE_SIZE.y + TRIGGER_CLEARANCE or below > trigger_depth:
		return false
	return _world_ray_clear(from + Vector2(0.0, SPRITE_SIZE.y + 2.0), chest, SOLID_MASK)


func _fall() -> void:
	fall_ticks += 1
	var dt := 1.0 / Engine.physics_ticks_per_second
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity") * gravity_scale
	var pull := WindZone.wind_at(_body.global_position + Vector2(0.0, SPRITE_SIZE.y * 0.5)) * WIND_WEIGHT if WindZone.any() else Vector2.ZERO
	_drift_speed += pull.x * dt
	_fall_speed = clampf(_fall_speed + (gravity + pull.y) * dt, 0.0, max_fall_speed)
	var motion := Vector2(_drift_speed * dt, _fall_speed * dt)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _cast_shape
	query.transform = _body.global_transform
	query.motion = motion
	query.collision_mask = SOLID_MASK
	var result := get_world_2d().direct_space_state.cast_motion(query)
	var safe := 1.0
	if result.size() == 2:
		safe = result[0]
	_body.position += motion * safe
	if safe < 1.0:
		_shatter()


func _shatter() -> void:
	var at := tip()
	for target in get_tree().get_nodes_in_group("switch_targets"):
		if target.global_position.distance_to(at) <= 16.0:
			target.hit(&"stalactite")
	_sprite.visible = false
	_set_state(State.BROKEN)
	_fall_speed = 0.0
	_drift_speed = 0.0
	_spawn_debris(at)
	_shake_near(at, 3.0, 0.25)


func _spawn_debris(at: Vector2) -> void:
	var host := get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var chunks := _make_dust(9, 0.8, Vector2(70.0, 190.0), Vector2.UP, 65.0, Color(0.95, 0.95, 0.95), Vector2(5.0, 1.0))
	chunks.gravity = Vector2(0.0, 700.0)
	chunks.damping_min = 0.0
	chunks.damping_max = 0.0
	chunks.scale_amount_min = 1.5
	chunks.scale_amount_max = 3.0
	chunks.color_ramp = null
	var puff := _make_dust(10, 0.7, Vector2(20.0, 80.0), Vector2.UP, 80.0, Color(0.7, 0.7, 0.75, 0.9), Vector2(7.0, 1.0))
	for particles: CPUParticles2D in [chunks, puff]:
		particles.add_to_group("debris")
		host.add_child(particles)
		_burst(particles, at)
		particles.finished.connect(particles.queue_free)
