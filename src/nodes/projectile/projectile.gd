class_name Projectile
extends CharacterBody2D

const DOT: Texture2D = preload("res://dot.png")
const TRAIL_LIFETIME: float = 0.12
const WIND_AIM_PASSES: int = 3
const MAX_FLIGHT_SECONDS: float = 4.0
const REFLECTED_MASK: int = 9

## Downward pull in px/s²
@export_range(0.0, 50000.0) var gravity: float = 2000.0
@export_range(1.0, 100.0) var knockback_force: float = 20.0
@export_range(1.0, 1000.0) var arc: float = 10.0
@export var color: Color = Color(1.0, 0.55, 0.2)

var shooter_position: Vector2 = Vector2.ZERO
var reflected: bool = false

var _trail: Line2D
var _trail_ages: Array[float] = []
var _trail_head := Vector2.ZERO
var _launch_frame: int = 0
var _steps: int = 0


func _ready() -> void:
	add_to_group("debris")
	_dress_head($Sprite2D)
	_trail = Line2D.new()
	_trail.top_level = true
	_trail.global_position = Vector2.ZERO
	_trail.width = 5.0
	_trail.width_curve = Curve.new()
	_trail.width_curve.add_point(Vector2(0.0, 0.0))
	_trail.width_curve.add_point(Vector2(1.0, 1.0))
	_trail.gradient = Gradient.new()
	_trail.gradient.set_color(0, Color(color, 0.0))
	_trail.gradient.set_color(1, Color(color, 0.9))
	_trail.z_index = -1
	add_child(_trail)


func _dress_head(head: Sprite2D) -> void:
	head.scale = Vector2(1.8, 1.8)
	head.modulate = color.lightened(0.3)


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
	sparks.color = color.lightened(0.2)
	sparks.color_ramp = Gradient.new()
	sparks.color_ramp.set_color(0, Color.WHITE)
	sparks.color_ramp.set_color(1, Color(1, 1, 1, 0))
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	parent.add_child(sparks)
	sparks.global_position = global_position
	sparks.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	velocity = step_velocity(velocity, global_position, gravity, delta, _launch_frame + _steps)
	_steps += 1
	var collision := move_and_collide(velocity * delta)
	_extend_trail(delta)
	if collision != null:
		_hit(collision.get_collider() as Node, collision.get_normal())
	elif _steps * delta >= MAX_FLIGHT_SECONDS:
		queue_free()


func _hit(collider: Node, _normal: Vector2) -> void:
	if collider is CrackedBlock and collider.breaks_from_projectile:
		collider.break_block()
	if reflected and collider is Enemy:
		collider.shot_down()
	if collider.is_in_group("switch_targets"):
		collider.hit(&"projectile")
	if collider is Player:
		collider.knockback(_knockback_direction(collider), knockback_force)
	destroy()


func _knockback_direction(player: Player) -> Vector2:
	var away := (player.global_position - shooter_position).normalized()
	if global_position.y >= player.global_position.y:
		return Vector2(away.x, -0.8).normalized()
	var side := signf(away.x) if away.x != 0.0 else signf(velocity.x)
	return Vector2(side, 0.0) if side != 0.0 else Vector2.DOWN


func launch(target_position: Vector2, shooter_pos: Vector2, arc_override := -1.0) -> void:
	shooter_position = shooter_pos
	_launch_frame = Engine.get_physics_frames()
	_steps = 0
	var tick := 1.0 / Engine.physics_ticks_per_second
	velocity = launch_velocity(global_position, target_position, arc_override if arc_override > 0.0 else arc, gravity, tick, _launch_frame)


func launch_straight(direction: Vector2, speed: float, shooter_pos: Vector2) -> void:
	shooter_position = shooter_pos
	_launch_frame = Engine.get_physics_frames()
	_steps = 0
	velocity = direction.normalized() * speed


## sends the shot back along the direction, it hits the world and enemies from now on and no longer the player
func reflect(direction: Vector2, speed_scale: float = 1.0) -> void:
	_switch_sides()
	velocity = direction.normalized() * velocity.length() * speed_scale


## like reflect, aimed so the shot lands on the spot it was fired from
func reflect_to_shooter(speed_scale: float = 1.0) -> void:
	var speed := velocity.length() * speed_scale
	_switch_sides()
	velocity = return_velocity(global_position, shooter_position, speed, gravity, 1.0 / Engine.physics_ticks_per_second)


func _switch_sides() -> void:
	reflected = true
	collision_mask = REFLECTED_MASK


func destroy() -> void:
	_burst()
	queue_free()


static func step_velocity(vel: Vector2, point: Vector2, pull: float, tick: float, frame: int) -> Vector2:
	vel.y += pull * tick
	if WindZone.any():
		vel += WindZone.wind_at(point, frame) * tick
	return vel


static func flight_ticks(from: Vector2, target: Vector2, arc_: float, pull: float, tick: float) -> int:
	var dy := target.y - from.y
	var height := minf(-arc_, dy - arc_)
	var seconds := sqrt(-2.0 * height / pull) + sqrt(2.0 * (dy - height) / pull)
	return maxi(1, roundi(seconds / tick))


## lands on target after flight_ticks steps of _physics_process
static func launch_velocity(from: Vector2, target: Vector2, arc_: float, pull: float, tick: float, frame: int = -1) -> Vector2:
	var ticks := flight_ticks(from, target, arc_, pull, tick)
	var seconds := ticks * tick
	var start := _velocity_over(from, target, ticks, pull, tick)
	if not WindZone.any():
		return start
	if frame < 0:
		frame = Engine.get_physics_frames()
	for i in WIND_AIM_PASSES:
		start += (target - _drift_landing(from, start, ticks, pull, tick, frame)) / seconds
	return start


## the speed that carries a shot from a spot to a target at roughly the given speed
static func return_velocity(from: Vector2, target: Vector2, speed: float, pull: float, tick: float) -> Vector2:
	var ticks := maxi(1, roundi(from.distance_to(target) / maxf(speed, 1.0) / tick))
	return _velocity_over(from, target, ticks, pull, tick)


static func _velocity_over(from: Vector2, target: Vector2, ticks: int, pull: float, tick: float) -> Vector2:
	var seconds := ticks * tick
	var drop := pull * tick * tick * ticks * (ticks + 1) * 0.5
	return Vector2((target.x - from.x) / seconds, (target.y - from.y - drop) / seconds)


static func _drift_landing(from: Vector2, start: Vector2, ticks: int, pull: float, tick: float, frame: int) -> Vector2:
	var point := from
	var vel := start
	for i in ticks:
		vel = step_velocity(vel, point, pull, tick, frame + i)
		point += vel * tick
	return point
