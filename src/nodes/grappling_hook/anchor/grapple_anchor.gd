extends Area2D

signal hit_hookable(position, collider)
signal failed
signal missed(position: Vector2, normal: Vector2)
signal carried(motion: Vector2)

const MAX_DISTANCE := 500.0
const LOOKAHEAD := 10.0
const FADE_TIME := 0.2

@export_range(1.00, 10000.0) var speed: float = 800.0
var _direction := Vector2.ZERO
var _max_distance := MAX_DISTANCE
var _distance_traveled := 0.0
var _target_position := Vector2.ZERO
var _is_hooked := false
var _is_fading := false
var _carrier: Node2D = null
var _carrier_at := Vector2.ZERO
var _carrier_offset := Vector2.ZERO


## How far from its start a shot can still hit something.
static func reach(shot_speed: float, ticks_per_second: int) -> float:
	var step := shot_speed / ticks_per_second
	return (ceilf(MAX_DISTANCE / step) - 1.0) * step + LOOKAHEAD


func _ready() -> void:
	set_physics_process(false)
	# Flies before the player each tick.
	process_physics_priority = -1
	add_to_group("grapple_anchor")


func shoot(start_pos: Vector2, target_pos: Vector2) -> void:
	global_position = start_pos
	reset_physics_interpolation()
	_target_position = target_pos
	_direction = (target_pos - start_pos).normalized()
	_distance_traveled = 0.0
	_is_hooked = false
	_is_fading = false
	set_physics_process(true)
	visible = true
	var level := get_tree().current_scene
	if level and not level.tree_exiting.is_connected(queue_free):
		level.tree_exiting.connect(queue_free)


func get_direction() -> Vector2:
	return _direction


func _physics_process(delta: float) -> void:
	if _is_hooked:
		_follow_carrier()
		return
	if _is_fading:
		return

	var previous_position := global_position
	var velocity = _direction * speed * delta
	global_position += velocity
	_distance_traveled += velocity.length()

	if _distance_traveled >= _max_distance:
		_on_failed()
		return

	# The ray covers the whole step; a ray at the new position only would let the anchor pass thin walls at low frame rates.
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(
		previous_position,
		global_position + _direction * LOOKAHEAD
	)
	query.exclude = [self]
	query.collide_with_areas = true
	var result = space_state.intersect_ray(query)

	if result:
		global_position = result.position
		if result.collider.is_in_group("Hookable"):
			_is_hooked = true
			if result.collider is Node2D:
				_carrier = result.collider
				_carrier_at = _carrier.global_position
				_carrier_offset = global_position - _carrier_at
			hit_hookable.emit(result.position, result.collider)
		else:
			set_physics_process(false)
			if result.collider.is_in_group("switch_targets"):
				result.collider.hit(&"hook")
			_on_failed(result.normal)


## Moves with whatever it bit, once per tick, before the player moves.
func _follow_carrier() -> void:
	if not is_instance_valid(_carrier):
		return
	var now := _carrier.global_position
	if now == _carrier_at:
		carried.emit(Vector2.ZERO)
		return
	_carrier_at = now
	var before := global_position
	global_position = now + _carrier_offset
	carried.emit(global_position - before)


func _on_failed(normal := Vector2.ZERO) -> void:
	if _is_fading:
		return

	_is_fading = true
	set_physics_process(false)
	missed.emit(global_position, normal)

	var tween = create_tween()
	tween.tween_interval(FADE_TIME)
	tween.tween_callback(func():
		failed.emit()
		queue_free()
	)
