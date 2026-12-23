class_name Stalactite
extends Trap

enum State { HANGING, WARNING, FALLING, BROKEN, GROWING }

const SPRITE_SIZE: Vector2 = Vector2(16.0, 32.0)
const GROW_TICKS: int = 30
const WIND_WEIGHT: float = 0.6
const SOLID_MASK: int = 1 | 1024
const TRIGGER_CLEARANCE: float = 8.0

@export_range(4.0, 200.0) var trigger_width: float = 24.0
@export_range(16.0, 800.0) var trigger_depth: float = 240.0
@export_range(0.3, 3.0) var warn_time: float = 0.4
@export_range(0.5, 3.0) var gravity_scale: float = 1.0
@export_range(200.0, 2000.0) var max_fall_speed: float = 900.0
@export var deadly_when_hanging: bool = false
@export_range(0.0, 60.0) var regrow_time: float = 0.0

var fall_ticks: int = 0
var body: Node2D
var sprite: Sprite2D

var state: State:
	get:
		return _state().state_index as State

var _dust: CPUParticles2D
var _cast_shape := ConvexPolygonShape2D.new()


func _setup() -> void:
	body = $Body
	sprite = $Body/Sprite2D
	MapKit.dress(sprite, &"stalactite")
	_cast_shape.points = PackedVector2Array([Vector2(-6.0, 2.0), Vector2(6.0, 2.0), Vector2(0.0, SPRITE_SIZE.y)])
	_dust = _make_dust(4, 0.55, Vector2(6.0, 24.0), Vector2.DOWN, 40.0, Color(0.75, 0.75, 0.78, 0.9), Vector2(5.0, 1.0))
	_dust.top_level = true
	_dust.modulate = MapKit.dust_of(self)
	add_child(_dust)


func tip() -> Vector2:
	return body.global_position + Vector2(0.0, SPRITE_SIZE.y)


func is_deadly_to_enemies() -> bool:
	return state == State.FALLING


func restore_body() -> void:
	body.position = Vector2.ZERO
	body.reset_physics_interpolation()
	sprite.visible = true


func puff_dust() -> void:
	_burst(_dust, global_position + Vector2(0.0, 3.0))


func wind_pull() -> Vector2:
	if not WindZone.any():
		return Vector2.ZERO
	return WindZone.wind_at(body.global_position + Vector2(0.0, SPRITE_SIZE.y * 0.5)) * WIND_WEIGHT


func move_body(motion: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _cast_shape
	query.transform = body.global_transform
	query.motion = motion
	query.collision_mask = SOLID_MASK
	var result := get_world_2d().direct_space_state.cast_motion(query)
	var safe := 1.0
	if result.size() == 2:
		safe = result[0]
	body.position += motion * safe
	return safe < 1.0


func sees_player() -> bool:
	var chest := _player.global_position + PLAYER_CHEST
	var from := global_position
	if absf(chest.x - from.x) > trigger_width:
		return false
	var below := chest.y - (from.y + SPRITE_SIZE.y)
	if below < -SPRITE_SIZE.y + TRIGGER_CLEARANCE or below > trigger_depth:
		return false
	return _world_ray_clear(from + Vector2(0.0, SPRITE_SIZE.y + 2.0), chest, SOLID_MASK)


func shatter() -> void:
	var at := tip()
	for target in get_tree().get_nodes_in_group(SwitchTarget.GROUP):
		if target.global_position.distance_to(at) <= 16.0:
			target.hit(&"stalactite")
	sprite.visible = false
	_spawn_debris(at)
	_shake_near(at, 3.0, 0.25)


func _reset_state() -> void:
	fall_ticks = 0
	restore_body()
	super()


func _on_deactivated() -> void:
	reset()


func _is_lethal() -> bool:
	return _state().is_lethal()


func _apply_pose() -> void:
	if sprite == null:
		return
	sprite.position = Vector2(-SPRITE_SIZE.x * 0.5, 0.0)
	sprite.scale = Vector2.ONE
	_state().pose()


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
		particles.modulate = MapKit.dust_of(self)
		particles.add_to_group(LevelManager.DEBRIS)
		host.add_child(particles)
		_burst(particles, at)
		particles.finished.connect(particles.queue_free)
