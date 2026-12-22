class_name Crusher
extends Trap

signal slam_started
signal slam_landed

enum Mode { TRIGGERED, CYCLE }
enum State { IDLE, WARN, SLAM, REST, RETURN }

const TILE: float = 16.0
const SOLID_MASK: int = 1 | 1024
const FACE_BAND: float = 6.0
const FACE_INSET: float = 3.0
const WINDUP: float = 3.0
const RETURN_EASE_TICKS: int = 18
const SQUASH_TICKS: int = 36
const LETHAL_GRACE_TICKS: int = 4
const SLAM_HISTORY: int = 64
const TRIGGER_MARGIN: float = 4.0
const PLAYER_SQUEEZE_SIZE := Vector2(10.0, 33.0)
const PLAYER_SQUEEZE_CENTER := Vector2(0.0, -12.5)

@export var size: Vector2i = Vector2i(2, 2)
@export var mode: Mode = Mode.TRIGGERED
@export_range(1.0, 20.0) var period: float = 3.0
@export_range(0.0, 1.0) var phase: float = 0.0
@export_range(0.3, 2.0) var warn_time: float = 0.4
@export_range(0.0, 5.0) var rest_time: float = 0.6
@export_range(16.0, 800.0) var max_travel: float = 160.0
@export_range(200.0, 2000.0) var slam_speed: float = 700.0
@export_range(500.0, 20000.0) var slam_accel: float = 4500.0
@export_range(20.0, 400.0) var return_speed: float = 70.0

var state: State:
	get:
		return _state().state_index as State

var travel: float = 0.0
var slam_ticks: int = 0
var return_ticks: int = 0
var slam_count: int = 0
var slam_started_ticks: Array[int] = []

var _speed: float = 0.0
var _since_impact: int = 999
var body: AnimatableBody2D
var art: Node2D
var _shape_node: CollisionShape2D
var _face_node: CollisionShape2D
var _cast_shape := RectangleShape2D.new()
var _squeeze_shape := RectangleShape2D.new()
var _impact_dust: CPUParticles2D
var _warn_dust: CPUParticles2D


func _setup() -> void:
	body = $Body
	art = $Body/Art
	_shape_node = $Body/CollisionShape2D
	_face_node = $Body/Face/CollisionShape2D
	var px := pixel_size()
	var rect := RectangleShape2D.new()
	rect.size = px
	_shape_node.shape = rect
	_cast_shape.size = px
	_squeeze_shape.size = PLAYER_SQUEEZE_SIZE
	var band := RectangleShape2D.new()
	band.size = Vector2(maxf(2.0, px.x - FACE_INSET * 2.0), FACE_BAND)
	_face_node.shape = band
	_face_node.position = Vector2(0.0, px.y * 0.5 - FACE_BAND * 0.5)
	_fit_art(px)
	_impact_dust = _make_dust(14, 0.7, Vector2(30.0, 110.0), Vector2.UP, 75.0, Color(0.8, 0.8, 0.84, 0.9), Vector2(px.x * 0.5, 1.0))
	_warn_dust = _make_dust(4, 0.6, Vector2(4.0, 20.0), Vector2.DOWN, 30.0, Color(0.7, 0.7, 0.74, 0.8), Vector2(px.x * 0.4, 1.0))
	for particles: CPUParticles2D in [_impact_dust, _warn_dust]:
		particles.top_level = true
		particles.modulate = MapKit.dust_of(self)
		add_child(particles)


func pixel_size() -> Vector2:
	return Vector2(maxi(size.x, 1), maxi(size.y, 1)) * TILE


func slam_direction() -> Vector2:
	return global_transform.y.normalized()


func face_point() -> Vector2:
	return body.global_position + slam_direction() * pixel_size().y * 0.5


func period_ticks() -> int:
	return maxi(1, int(round(period * Engine.physics_ticks_per_second)))


func warn_ticks() -> int:
	return clampi(int(round(warn_time * Engine.physics_ticks_per_second)), 1, maxi(1, period_ticks() - 1))


func _reset_state() -> void:
	_speed = 0.0
	travel = 0.0
	_since_impact = 999
	slam_ticks = 0
	return_ticks = 0
	slam_count = 0
	slam_started_ticks.clear()
	body.position = Vector2.ZERO
	body.reset_physics_interpolation()
	super()


func is_deadly_to_enemies() -> bool:
	return state == State.SLAM


func _on_deactivated() -> void:
	reset()


func _is_lethal() -> bool:
	return _state().is_lethal()


func _step() -> void:
	_since_impact += 1
	super()
	_squeeze_check()


func wants_to_slam() -> bool:
	if mode == Mode.CYCLE:
		var total := period_ticks()
		var offset := int(round(phase * total))
		return (_tick + offset) % total == total - warn_ticks()
	return _player_in_path()


func _player_in_path() -> bool:
	var px := pixel_size()
	var chest := _player.global_position + PLAYER_CHEST
	var rel := global_transform.affine_inverse() * chest
	var reach := max_travel + 24.0
	if absf(rel.x) > px.x * 0.5 + TRIGGER_MARGIN:
		return false
	var beyond := rel.y - px.y * 0.5
	if beyond < -TRIGGER_MARGIN or beyond > reach:
		return false
	var from := body.global_position + slam_direction() * (px.y * 0.5 + 2.0)
	return _world_ray_clear(from, chest, SOLID_MASK)


func begin_slam() -> void:
	_speed = 0.0
	slam_ticks = 0
	slam_count += 1
	slam_started_ticks.append(_tick)
	if slam_started_ticks.size() > SLAM_HISTORY:
		slam_started_ticks.pop_front()
	slam_started.emit()


func begin_return() -> void:
	return_ticks = 0
	_speed = 0.0


func slam_step() -> bool:
	var dt := 1.0 / Engine.physics_ticks_per_second
	_speed = minf(_speed + slam_accel * dt, slam_speed)
	var wanted := minf(_speed * dt, max_travel - travel)
	var moved := _move_along(wanted)
	var blocked := moved < wanted - 0.001
	if not blocked and travel < max_travel - 0.001:
		return false
	_speed = 0.0
	if blocked:
		_since_impact = 0
		_burst(_impact_dust, face_point(), body.global_rotation)
		_shake_near(face_point(), 5.0, 0.35)
	slam_landed.emit()
	return true


func puff_warning_dust() -> void:
	_burst(_warn_dust, body.global_position - slam_direction() * pixel_size().y * 0.5, body.global_rotation)


func retract(state_ticks_now: int) -> bool:
	return_ticks += 1
	var dt := 1.0 / Engine.physics_ticks_per_second
	var ease_in := clampf(float(state_ticks_now) / RETURN_EASE_TICKS, 0.0, 1.0)
	_speed = return_speed * ease_in * ease_in
	var moved := minf(_speed * dt, travel)
	travel -= moved
	body.position = Vector2(0.0, travel)
	if travel > 0.0001:
		return false
	travel = 0.0
	body.position = Vector2.ZERO
	return true


func _move_along(distance: float) -> float:
	if distance <= 0.0:
		return 0.0
	var motion := slam_direction() * distance
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _cast_shape
	query.transform = body.global_transform
	query.motion = motion
	query.collision_mask = SOLID_MASK
	query.exclude = [body.get_rid()]
	var result := get_world_2d().direct_space_state.cast_motion(query)
	var safe := 1.0
	if result.size() == 2:
		safe = result[0]
	var moved := distance * safe
	travel += moved
	body.position = Vector2(0.0, travel)
	return moved


func _squeeze_check() -> void:
	if state != State.RETURN and not _state().is_lethal():
		return
	if _player.is_dead:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _squeeze_shape
	query.transform = Transform2D(0.0, _player.global_position + PLAYER_SQUEEZE_CENTER)
	query.collision_mask = SOLID_MASK
	query.collide_with_areas = false
	var own := body.get_rid()
	var touches_us := false
	var touches_other := false
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
		if hit["rid"] == own:
			touches_us = true
		else:
			touches_other = true
	if touches_us and touches_other:
		_player.die()


func _apply_pose() -> void:
	if art == null:
		return
	art.position = Vector2.ZERO
	art.scale = Vector2.ONE
	_state().pose()
	if _since_impact < SQUASH_TICKS:
		var t := float(_since_impact)
		var s := 0.13 * exp(-t / 7.0) * cos(0.5 * t)
		art.scale = Vector2(1.0 + s * 0.7, 1.0 - s)
		art.position.y += pixel_size().y * 0.5 * (1.0 - art.scale.y)


func _fit_art(px: Vector2) -> void:
	var origin := -px * 0.5
	var shell: NinePatchRect = $Body/Art/Shell
	shell.texture = $KitDress.texture(shell.texture)
	shell.position = origin
	shell.size = px
	var teeth: TextureRect = $Body/Art/Teeth
	var tooth_height := teeth.texture.get_height()
	teeth.position = origin + Vector2(FACE_INSET, px.y - tooth_height)
	teeth.size = Vector2(px.x - FACE_INSET * 2.0, tooth_height)
