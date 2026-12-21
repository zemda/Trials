class_name Pendulum
extends Trap

const LINK_TEXTURE: Texture2D = preload("res://assets/sprites/player/hook/link.png")
const ANCHOR_TEXTURE: Texture2D = preload("res://assets/sprites/traps/rail_cap.svg")
const SPRITE_RADIUS: float = 10.0
const HIT_RATIO: float = 0.85
const TRAIL_STEPS: int = 6
const TRAIL_STEP_TICKS: float = 1.5
const ARC_STEPS: int = 32
const GRAVITY: float = 980.0
const TRAIL_COLOR: Color = Color(0.62, 0.42, 1.0)

@export_range(24.0, 400.0) var length: float = 96.0
@export_range(6.0, 32.0) var ball_radius: float = 10.0
@export_range(10.0, 170.0) var max_angle: float = 60.0
@export_range(0.4, 3.0) var speed_scale: float = 1.0
@export_range(0.0, 1.0) var phase: float = 0.0
@export var full_circle: bool = false

var _ball: Node2D
var _sprite: Sprite2D
var _anchor: Texture2D
var _link: Texture2D = LINK_TEXTURE
var _shape := CircleShape2D.new()
var _last_step_frame: int = -100
var _previous_tip: Vector2 = Vector2.ZERO


func _setup() -> void:
	_anchor = $AnchorDress.texture(ANCHOR_TEXTURE)
	_link = MapKit.texture_for(self, &"chain_link", LINK_TEXTURE)
	_ball = $Ball
	_sprite = $Ball/Sprite2D
	_shape.radius = ball_radius * HIT_RATIO
	$Ball/HazardArea/CollisionShape2D.shape = _shape
	_sprite.scale = Vector2.ONE * (ball_radius / SPRITE_RADIUS)


func period() -> float:
	return TAU * sqrt(length / GRAVITY) * speed_scale


func angle_at(ticks: float) -> float:
	var cycle := ticks / (period() * float(Engine.physics_ticks_per_second)) + phase
	if full_circle:
		return TAU * cycle
	return deg_to_rad(max_angle) * sin(TAU * cycle)


func ball_position() -> Vector2:
	return _ball.global_position


func _point_at(angle: float) -> Vector2:
	return Vector2(sin(angle), cos(angle)) * length


func _step() -> void:
	_last_step_frame = Engine.get_physics_frames()


func _apply_pose() -> void:
	_previous_tip = _ball.position
	_ball.position = _point_at(angle_at(float(_tick)))


func _reset_state() -> void:
	_ball.position = _point_at(angle_at(0.0))
	_previous_tip = _ball.position
	_ball.reset_physics_interpolation()


func _on_active_changed() -> void:
	super()
	set_process(active)


func _on_deactivated() -> void:
	_previous_tip = _ball.position
	queue_redraw()


func is_deadly_to_enemies() -> bool:
	return true


func drawn_tip() -> Vector2:
	return _previous_tip.lerp(_ball.position, Engine.get_physics_interpolation_fraction())


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _ball == null:
		return
	var tip := drawn_tip()
	if not full_circle:
		_draw_arc_guide()
	_draw_trail(tip)
	_draw_chain(tip)
	draw_set_transform(Vector2.ZERO)
	draw_texture(_anchor, -_anchor.get_size() / 2.0)


func _draw_arc_guide() -> void:
	var points := PackedVector2Array()
	var limit := deg_to_rad(max_angle)
	for i in ARC_STEPS + 1:
		points.append(_point_at(lerpf(-limit, limit, float(i) / ARC_STEPS)))
	draw_polyline(points, Color(1.0, 1.0, 1.0, 0.08), 1.0)
	for end in [-limit, limit]:
		draw_circle(_point_at(end), 1.5, Color(1.0, 1.0, 1.0, 0.25))


func _draw_trail(tip: Vector2) -> void:
	if Engine.get_physics_frames() - _last_step_frame > 1:
		return
	var now := float(_tick) - 1.0 + Engine.get_physics_interpolation_fraction()
	var previous := tip
	for i in range(1, TRAIL_STEPS + 1):
		var point := _point_at(angle_at(now - float(i) * TRAIL_STEP_TICKS))
		var fade := 1.0 - float(i) / float(TRAIL_STEPS + 1)
		draw_line(previous, point, Color(TRAIL_COLOR, 0.55 * fade), maxf(1.0, ball_radius * 0.5 * fade))
		previous = point


func _draw_chain(tip: Vector2) -> void:
	var distance := tip.length()
	if distance < 1.0:
		return
	var direction := tip / distance
	var angle := direction.angle() - PI / 2.0
	var half := _link.get_size() / 2.0
	var step := _link.get_size().y - 1.0
	var count := int(maxf(distance - ball_radius, 0.0) / step)
	for i in count:
		var centre := direction * (float(i) * step + half.y + 2.0)
		draw_set_transform(centre, angle)
		draw_texture(_link, -half)
