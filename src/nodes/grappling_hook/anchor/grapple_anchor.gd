class_name GrappleAnchor
extends Area2D

signal hit_hookable(at: Vector2, target: Node2D)
signal failed
signal missed(at: Vector2, normal: Vector2)
signal carried(motion: Vector2)

const GROUP := &"grapple_anchor"
const SPEED := 800.0
const MAX_DISTANCE := 500.0
const LOOKAHEAD := 10.0
const FADE_TIME := 0.2

var _direction := Vector2.ZERO
var _distance_traveled := 0.0
var _is_hooked := false
var _is_fading := false
var _carrier: Node2D = null
var _carrier_at := Vector2.ZERO
var _carrier_offset := Vector2.ZERO


static func reach(ticks_per_second: int) -> float:
	var step := SPEED / ticks_per_second
	return (ceilf(MAX_DISTANCE / step) - 1.0) * step + LOOKAHEAD


func _ready() -> void:
	set_physics_process(false)
	# flies before the player each tick
	process_physics_priority = -1
	add_to_group(GROUP)


func shoot(start_pos: Vector2, target_pos: Vector2) -> void:
	global_position = start_pos
	reset_physics_interpolation()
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


func is_fading() -> bool:
	return _is_fading


func _physics_process(delta: float) -> void:
	if _is_hooked:
		_follow_carrier()
		return
	if _is_fading:
		return

	var previous_position := global_position
	var step := _direction * SPEED * delta
	global_position += step
	_distance_traveled += step.length()

	if _distance_traveled >= MAX_DISTANCE:
		_on_failed()
		return

	# the ray covers the whole step so a long frame cannot pass a thin wall
	var query := PhysicsRayQueryParameters2D.create(previous_position, global_position + _direction * LOOKAHEAD)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return

	global_position = result.position
	var collider: Object = result.collider
	if collider.is_in_group(GrapplingHook.HOOKABLE):
		_is_hooked = true
		_carrier = collider as Node2D
		if _carrier != null:
			_carrier_at = _carrier.global_position
			_carrier_offset = global_position - _carrier_at
		hit_hookable.emit(result.position, _carrier)
	else:
		set_physics_process(false)
		if collider.is_in_group(SwitchTarget.GROUP):
			collider.hit(&"hook")
		elif collider.has_method(&"hit_by_hook"):
			collider.hit_by_hook()
		_on_failed(result.normal)


func _follow_carrier() -> void:
	if not is_instance_valid(_carrier):
		failed.emit()
		queue_free()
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

	var tween := create_tween()
	tween.tween_interval(FADE_TIME)
	tween.tween_callback(func() -> void:
		failed.emit()
		queue_free()
	)
