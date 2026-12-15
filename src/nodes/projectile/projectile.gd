class_name Projectile
extends CharacterBody2D


@export_range(1.00, 50000.0) var projectile_speed: float = 2000.0
@export_range(1.00, 100.0) var knockback_force: float = 20.0
@export_range(1.0, 1000.0) var arc: float = 10.0

var is_shooter_on_ceiling: bool = false
var shooter_position: Vector2 = Vector2.ZERO

const DOT: Texture2D = preload("res://dot.png")
const COLOR: Color = Color(1.0, 0.55, 0.2)
# Seconds a trail point lives; time based so the trail looks the same at any frame rate.
const TRAIL_LIFETIME: float = 0.12
const WIND_AIM_PASSES: int = 3

# Trail points are world positions: a top level Line2D stays where it was drawn.
var _trail: Line2D
var _trail_ages: Array[float] = []
var _trail_head := Vector2.ZERO
var _launch_frame: int = 0
var _steps: int = 0


func _ready() -> void:
	# Only the picture grows; the collision shapes stay as they are.
	var head: Sprite2D = $Sprite2D
	head.scale = Vector2(1.8, 1.8)
	head.modulate = COLOR.lightened(0.3)
	_trail = Line2D.new()
	_trail.top_level = true
	_trail.global_position = Vector2.ZERO
	_trail.width = 5.0
	_trail.width_curve = Curve.new()
	_trail.width_curve.add_point(Vector2(0.0, 0.0))
	_trail.width_curve.add_point(Vector2(1.0, 1.0))
	_trail.gradient = Gradient.new()
	_trail.gradient.set_color(0, Color(COLOR, 0.0))
	_trail.gradient.set_color(1, Color(COLOR, 0.9))
	_trail.z_index = -1
	add_child(_trail)


func _extend_trail(delta: float) -> void:
	if _trail.get_point_count() > 0:
		_trail.set_point_position(_trail.get_point_count() - 1, _trail_head)
	for i in _trail_ages.size():
		_trail_ages[i] += delta
	while not _trail_ages.is_empty() and _trail_ages[0] > TRAIL_LIFETIME:
		_trail_ages.remove_at(0)
		_trail.remove_point(0)
	_trail.add_point(global_position)
	_trail_ages.append(0.0)
	_trail_head = global_position


func _process(_delta: float) -> void:
	var count := _trail.get_point_count()
	if count >= 2 and is_physics_interpolated_and_enabled():
		var from := _trail.get_point_position(count - 2)
		_trail.set_point_position(count - 1, from.lerp(_trail_head, Engine.get_physics_interpolation_fraction()))


func _burst() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var sparks := CPUParticles2D.new()
	sparks.texture = DOT
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 12
	sparks.lifetime = 0.3
	sparks.direction = Vector2.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 50.0
	sparks.initial_velocity_max = 140.0
	sparks.damping_min = 120.0
	sparks.damping_max = 200.0
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 1.8
	sparks.color = COLOR.lightened(0.2)
	sparks.color_ramp = Gradient.new()
	sparks.color_ramp.set_color(0, Color.WHITE)
	sparks.color_ramp.set_color(1, Color(1, 1, 1, 0))
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	parent.add_child(sparks)
	sparks.global_position = global_position
	sparks.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	velocity = step_velocity(velocity, global_position, projectile_speed, delta, _launch_frame + _steps)
	_steps += 1
	var collision = move_and_collide(velocity * delta)
	_extend_trail(delta)
	
	if collision:
		var collider = collision.get_collider()
		if collider is CrackedBlock and collider.breaks_from_projectile:
			collider.break_block()
		if collider.is_in_group("switch_targets"):
			collider.hit(&"projectile")
		if collider is Player:
			var base_direction = (collider.global_position - shooter_position).normalized()
			var knockback_direction = base_direction
			
			var hitting_from_above = global_position.y < collider.global_position.y
			
			if hitting_from_above:
				knockback_direction = Vector2(base_direction.x, 0.0).normalized()
			else:
				knockback_direction = Vector2(base_direction.x, -0.8).normalized()
			
			collider.knockback(knockback_direction, knockback_force)
			
		destroy()


func launch(target_position: Vector2, shooter_pos: Vector2, arc_override := -1.0) -> void:
	shooter_position = shooter_pos
	var arc_ := arc_override if arc_override > 0.0 else (1.0 if is_shooter_on_ceiling else arc)
	_launch_frame = Engine.get_physics_frames()
	_steps = 0
	velocity = launch_velocity(global_position, target_position, arc_, projectile_speed, _tick(), _launch_frame)
	$Area2D.monitoring = true


func destroy() -> void:
	_burst()
	queue_free()


func get_flight_time(target: Vector2, from: Vector2) -> float:
	var arc_ := 1.0 if is_shooter_on_ceiling else arc
	return flight_ticks(from, target, arc_, projectile_speed, _tick()) * _tick()


static func _tick() -> float:
	return 1.0 / Engine.physics_ticks_per_second


static func step_velocity(vel: Vector2, point: Vector2, gravity: float, tick: float, frame: int) -> Vector2:
	vel.y += gravity * tick
	if WindZone.any():
		vel += WindZone.wind_at(point, frame) * tick
	return vel


static func flight_ticks(from: Vector2, target: Vector2, arc_: float, gravity: float, tick: float) -> int:
	var dy := target.y - from.y
	var height := minf(-arc_, dy - arc_)
	var seconds := sqrt(-2.0 * height / gravity) + sqrt(2.0 * (dy - height) / gravity)
	return maxi(1, roundi(seconds / tick))


## Velocity that makes the per tick integration of _physics_process land on target after flight_ticks.
static func launch_velocity(from: Vector2, target: Vector2, arc_: float, gravity: float, tick: float, frame: int = -1) -> Vector2:
	var ticks := flight_ticks(from, target, arc_, gravity, tick)
	var seconds := ticks * tick
	var drop := gravity * tick * tick * ticks * (ticks + 1) * 0.5
	var launch := Vector2((target.x - from.x) / seconds, (target.y - from.y - drop) / seconds)
	if not WindZone.any():
		return launch
	if frame < 0:
		frame = Engine.get_physics_frames()
	for i in WIND_AIM_PASSES:
		launch += (target - _drift_landing(from, launch, ticks, gravity, tick, frame)) / seconds
	return launch


static func _drift_landing(from: Vector2, launch: Vector2, ticks: int, gravity: float, tick: float, frame: int) -> Vector2:
	var point := from
	var vel := launch
	for i in ticks:
		vel = step_velocity(vel, point, gravity, tick, frame + i)
		point += vel * tick
	return point
