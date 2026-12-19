class_name Crusher
extends Trap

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

## Size in tiles. The block slams along its local down direction, rotate the node to change it.
@export var size: Vector2i = Vector2i(2, 2)
## Triggered waits for the player in its path, cycle slams on a fixed period.
@export var mode: Mode = Mode.TRIGGERED
## Seconds between the starts of two slams in cycle mode. Must be longer than the whole slam, rest and return.
@export_range(1.0, 20.0) var period: float = 3.0
## Offset of the cycle as a fraction of the period.
@export_range(0.0, 1.0) var phase: float = 0.0
## Shaking time announcing every slam, s.
@export_range(0.3, 2.0) var warn_time: float = 0.4
## Seconds it stays down after hitting something.
@export_range(0.0, 5.0) var rest_time: float = 0.6
## Furthest it travels from its rest position, px.
@export_range(16.0, 800.0) var max_travel: float = 160.0
## Top speed of the slam, px/s.
@export_range(200.0, 2000.0) var slam_speed: float = 700.0
## Acceleration of the slam, px/s squared.
@export_range(500.0, 20000.0) var slam_accel: float = 4500.0
## Speed of the slow return, px/s.
@export_range(20.0, 400.0) var return_speed: float = 70.0

var state: State = State.IDLE
var travel: float = 0.0
var slam_ticks: int = 0
var return_ticks: int = 0
var slam_count: int = 0
var slam_started_ticks: Array[int] = []

var _state_tick: int = 0
var _speed: float = 0.0
var _since_impact: int = 999
var _body: AnimatableBody2D
var _art: Node2D
var _shape_node: CollisionShape2D
var _face_node: CollisionShape2D
var _cast_shape := RectangleShape2D.new()
var _squeeze_shape := RectangleShape2D.new()
var _impact_dust: CPUParticles2D
var _warn_dust: CPUParticles2D
var _body_tex: Texture2D = preload("res://assets/sprites/traps/crusher_body.svg")
var _face_tex: Texture2D = preload("res://assets/sprites/traps/crusher_face.svg")


func _setup() -> void:
	_body = $Body
	_art = $Body/Art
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
	_art.draw.connect(_draw_art)
	_art.queue_redraw()
	_impact_dust = _make_dust(14, 0.7, Vector2(30.0, 110.0), Vector2.UP, 75.0, Color(0.8, 0.8, 0.84, 0.9), Vector2(px.x * 0.5, 1.0))
	_warn_dust = _make_dust(4, 0.6, Vector2(4.0, 20.0), Vector2.DOWN, 30.0, Color(0.7, 0.7, 0.74, 0.8), Vector2(px.x * 0.4, 1.0))
	for particles in [_impact_dust, _warn_dust]:
		particles.top_level = true
		add_child(particles)


func pixel_size() -> Vector2:
	return Vector2(maxi(size.x, 1), maxi(size.y, 1)) * TILE


func slam_direction() -> Vector2:
	return global_transform.y.normalized()


func face_point() -> Vector2:
	return _body.global_position + slam_direction() * pixel_size().y * 0.5


func state_ticks() -> int:
	return _state_tick


func period_ticks() -> int:
	return maxi(1, int(round(period * Engine.physics_ticks_per_second)))


func warn_ticks() -> int:
	return clampi(int(round(warn_time * Engine.physics_ticks_per_second)), 1, maxi(1, period_ticks() - 1))


func body_rid() -> RID:
	return _body.get_rid()


func _reset_state() -> void:
	state = State.IDLE
	_state_tick = 0
	_speed = 0.0
	travel = 0.0
	_since_impact = 999
	slam_ticks = 0
	return_ticks = 0
	slam_count = 0
	slam_started_ticks.clear()
	_body.position = Vector2.ZERO
	_body.reset_physics_interpolation()


func _on_deactivated() -> void:
	reset()


func _is_lethal() -> bool:
	return state == State.SLAM or (state == State.REST and _state_tick <= LETHAL_GRACE_TICKS)


func _set_state(next: State) -> void:
	state = next
	_state_tick = 0


func _step() -> void:
	_state_tick += 1
	_since_impact += 1
	match state:
		State.IDLE:
			if _wants_to_slam():
				_set_state(State.WARN)
		State.WARN:
			if _state_tick % 8 == 1:
				_burst(_warn_dust, _body.global_position - slam_direction() * pixel_size().y * 0.5, _body.global_rotation)
			if _state_tick >= warn_ticks():
				_begin_slam()
		State.SLAM:
			slam_ticks += 1
			_slam()
		State.REST:
			if _state_tick >= int(round(rest_time * Engine.physics_ticks_per_second)):
				_set_state(State.RETURN)
				return_ticks = 0
				_speed = 0.0
		State.RETURN:
			return_ticks += 1
			_retract()
	_squeeze_check()


func _wants_to_slam() -> bool:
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
	var from := _body.global_position + slam_direction() * (px.y * 0.5 + 2.0)
	return _world_ray_clear(from, chest, SOLID_MASK)


func _begin_slam() -> void:
	_set_state(State.SLAM)
	_speed = 0.0
	slam_ticks = 0
	slam_count += 1
	slam_started_ticks.append(_tick)
	if slam_started_ticks.size() > SLAM_HISTORY:
		slam_started_ticks.pop_front()


func _slam() -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	_speed = minf(_speed + slam_accel * dt, slam_speed)
	var wanted := minf(_speed * dt, max_travel - travel)
	var moved := _move_along(wanted)
	var blocked := moved < wanted - 0.001
	if blocked or travel >= max_travel - 0.001:
		_land(blocked)


func _land(hit_something: bool) -> void:
	_set_state(State.REST)
	_speed = 0.0
	if hit_something:
		_since_impact = 0
		_burst(_impact_dust, face_point(), _body.global_rotation)
		_shake_near(face_point(), 5.0, 0.35)


func _retract() -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var ease_in := clampf(float(_state_tick) / RETURN_EASE_TICKS, 0.0, 1.0)
	_speed = return_speed * ease_in * ease_in
	var moved := minf(_speed * dt, travel)
	travel -= moved
	_body.position = Vector2(0.0, travel)
	if travel <= 0.0001:
		travel = 0.0
		_body.position = Vector2.ZERO
		_set_state(State.IDLE)


func _move_along(distance: float) -> float:
	if distance <= 0.0:
		return 0.0
	var motion := slam_direction() * distance
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _cast_shape
	query.transform = _body.global_transform
	query.motion = motion
	query.collision_mask = SOLID_MASK
	query.exclude = [_body.get_rid()]
	var result := get_world_2d().direct_space_state.cast_motion(query)
	var safe := 1.0
	if result.size() == 2:
		safe = result[0]
	var moved := distance * safe
	travel += moved
	_body.position = Vector2(0.0, travel)
	return moved


func _squeeze_check() -> void:
	if state != State.SLAM and state != State.RETURN and not (state == State.REST and _state_tick <= LETHAL_GRACE_TICKS):
		return
	if _player.is_dead:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _squeeze_shape
	query.transform = Transform2D(0.0, _player.global_position + PLAYER_SQUEEZE_CENTER)
	query.collision_mask = SOLID_MASK
	query.collide_with_areas = false
	var own := _body.get_rid()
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
	if _art == null:
		return
	var px := pixel_size()
	var offset := Vector2.ZERO
	var scale_now := Vector2.ONE
	if state == State.WARN:
		var total := float(warn_ticks())
		var progress := clampf(float(_state_tick) / total, 0.0, 1.0)
		offset.x = sin(float(_state_tick) * 2.1) * lerpf(0.3, 1.4, progress)
		offset.y = -WINDUP * progress * progress
	if _since_impact < SQUASH_TICKS:
		var t := float(_since_impact)
		var s := 0.13 * exp(-t / 7.0) * cos(0.5 * t)
		scale_now = Vector2(1.0 + s * 0.7, 1.0 - s)
		offset.y += px.y * 0.5 * (1.0 - scale_now.y)
	_art.position = offset
	_art.scale = scale_now


func _draw_art() -> void:
	var px := pixel_size()
	var origin := -px * 0.5
	var border := 8.0
	var tex_size := _body_tex.get_size()
	var inner_src := tex_size - Vector2(border * 2.0, border * 2.0)
	var inner_dst := px - Vector2(border * 2.0, border * 2.0)
	var xs_src := [0.0, border, tex_size.x - border]
	var ys_src := [0.0, border, tex_size.y - border]
	var xs_dst := [0.0, border, px.x - border]
	var ys_dst := [0.0, border, px.y - border]
	var w_src := [border, inner_src.x, border]
	var h_src := [border, inner_src.y, border]
	var w_dst := [border, inner_dst.x, border]
	var h_dst := [border, inner_dst.y, border]
	for iy in 3:
		for ix in 3:
			if w_dst[ix] <= 0.0 or h_dst[iy] <= 0.0:
				continue
			var src := Rect2(xs_src[ix], ys_src[iy], w_src[ix], h_src[iy])
			var dst := Rect2(origin + Vector2(xs_dst[ix], ys_dst[iy]), Vector2(w_dst[ix], h_dst[iy]))
			_art.draw_texture_rect_region(_body_tex, dst, src)
	var tooth := _face_tex.get_size()
	var x := origin.x + FACE_INSET
	var right := origin.x + px.x - FACE_INSET
	var y := origin.y + px.y - tooth.y
	while x < right - 0.5:
		var width := minf(tooth.x, right - x)
		_art.draw_texture_rect_region(_face_tex, Rect2(x, y, width, tooth.y), Rect2(0.0, 0.0, width, tooth.y))
		x += tooth.x
