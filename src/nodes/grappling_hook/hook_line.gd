class_name HookLine
extends Node2D

const HEAD_TEXTURE := preload("res://assets/sprites/player/grapple/hook_head.svg")
const PUFF_TEXTURE := preload("res://assets/sprites/player/grapple/hook_puff.svg")
const HEAD_SIZE := Vector2(13, 11)
const HEAD_TIP := Vector2(12, 5.5)
const HEAD_EYE := 9.5
const OPEN := 0
const CLOSING := 1
const BITING := 2
const PUFF_SIZE := Vector2(13, 11)
const PUFF_FRAMES := 4
const PUFF_TIME := 0.24
const THROW_WAVE := 3.0
const THROW_DECAY := 0.11
const RECOIL_WAVE := 2.0
const RECOIL_DECAY := 0.07
const RECOIL_RATE := 15.0
const CLOSE_TIME := 0.025
const BITE_TIME := 0.1
const BITE_DEPTH := 2.5
const BITE_REST := 1.0
const RETRACT_TIME := 0.15
const GATHER_TIME := 0.08
const WHIP_WAVE := 2.5
const FRONT := 3
const ROPE_Z := 2

## the held rope from the hand out, in the world
var held_path := Callable()
## where fists end the held rope part of the way through a tick, INF when it runs on to this node
var fists := Callable()

# _flying, _attached or _retracting while the rope is shown
var _shape := Callable()
var _time := 0.0
var _anchor: Node2D = null
var _anchor_before_tick := Vector2.ZERO
var _origin_before_tick := Vector2.ZERO
var _flight_direction := Vector2.ZERO
var _path: Array[Vector2] = []
var _head_visible := false
var _head_tip := Vector2.ZERO
var _head_angle := 0.0
var _head_frame := OPEN
var _puff_at := Vector2.ZERO
var _puff_normal := Vector2.UP
var _puff_time := -1.0
var _shift := Vector2.ZERO
var _fraction := 1.0
var _end := Vector2.ZERO
var _fist_at := Vector2.ZERO
var _in_fists := 0.0
var _driven := false

@onready var _rope: Line2D = $Rope


func _enter_tree() -> void:
	get_tree().physics_frame.connect(_remember_tick)


func _exit_tree() -> void:
	get_tree().physics_frame.disconnect(_remember_tick)


func _ready() -> void:
	set_process(false)
	_rope.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
		_origin_before_tick = global_position
		drop_leftovers()


## a recording steps it with advance() and it lies flat among the parts of a figure
func drive() -> void:
	_driven = true
	z_index = 0
	_rope.z_index = 0
	_rope.show_behind_parent = true


func is_drawing() -> bool:
	return _shape.is_valid() or _puff_time >= 0.0


func shot(anchor: Node2D, direction: Vector2) -> void:
	_anchor = anchor
	_anchor_before_tick = anchor.global_position
	_flight_direction = direction
	_begin(_flying)


func attached() -> void:
	if _shape != _flying:
		_flight_direction = Vector2.ZERO
	_begin(_attached)


func missed(at: Vector2, normal: Vector2) -> void:
	if normal != Vector2.ZERO:
		_puff_at = at
		_puff_normal = normal
		_puff_time = 0.0
	retract()


func retract() -> void:
	if _shape == _flying and is_instance_valid(_anchor):
		_path = [global_position, _anchor.global_position]
	elif _shape == _attached and (held_path.call() as PackedVector2Array).size() >= 2:
		_path.assign(held_path.call())
	else:
		return
	_anchor = null
	_begin(_retracting)


func anchor_lost() -> void:
	if _shape == _flying or _shape == _attached:
		clear()


func clear() -> void:
	_shape = Callable()
	_anchor = null
	_puff_time = -1.0
	_head_visible = false
	_rope.visible = false
	queue_redraw()


func drop_leftovers() -> void:
	if _shape == _retracting:
		_shape = Callable()
	_puff_time = -1.0


func _begin(shape: Callable) -> void:
	_shape = shape
	_time = 0.0
	if _driven:
		return
	z_index = FRONT if shape == _attached else 0
	_rope.z_index = ROPE_Z - z_index
	set_process(true)


func _remember_tick() -> void:
	_origin_before_tick = global_position
	if is_instance_valid(_anchor):
		_anchor_before_tick = _anchor.global_position


func _process(delta: float) -> void:
	advance(delta)
	if not is_drawing():
		set_process(false)


func advance(delta: float) -> void:
	_time += delta
	if _puff_time >= 0.0:
		_puff_time += delta
		if _puff_time >= PUFF_TIME:
			_puff_time = -1.0
	_update_view()
	_gather(delta)
	_head_visible = false
	var points: PackedVector2Array = _shape.call() if _shape.is_valid() else PackedVector2Array()
	_rope.points = points
	_rope.visible = points.size() >= 2
	queue_redraw()


func _update_view() -> void:
	var interpolated := is_physics_interpolated_and_enabled()
	_fraction = Engine.get_physics_interpolation_fraction() if interpolated else 1.0
	_shift = Vector2.ZERO
	if interpolated:
		_shift = global_position - _origin_before_tick.lerp(global_position, _fraction)


# a world point in this node's space, shifted like the interpolated player
func _shown(world: Vector2) -> Vector2:
	return to_local(world) + _shift


func _flying() -> PackedVector2Array:
	if not is_instance_valid(_anchor):
		_shape = Callable()
		return PackedVector2Array()
	var tip := _shown(_anchor_before_tick.lerp(_anchor.global_position, _fraction))
	_show_head(tip, _flight_direction.angle(), OPEN)
	var amplitude := THROW_WAVE * exp(-_time / THROW_DECAY)
	return _rope_from_head(PackedVector2Array([Vector2.ZERO, tip]), amplitude, true)


func _attached() -> PackedVector2Array:
	var world: PackedVector2Array = held_path.call()
	if world.size() < 2:
		return PackedVector2Array()
	var path := PackedVector2Array([_end])
	for i in range(1, world.size()):
		path.append(_shown(world[i]))
	if is_instance_valid(_anchor) and _anchor_before_tick != _anchor.global_position:
		path[-1] += _anchor_before_tick.lerp(_anchor.global_position, _fraction) - _anchor.global_position
	var along := (path[-1] - path[-2]).normalized()
	if _flight_direction == Vector2.ZERO:
		_flight_direction = along
	var angle := lerp_angle(_flight_direction.angle(), along.angle(), smoothstep(0.0, BITE_TIME, _time))
	var depth := BITE_DEPTH * _time / CLOSE_TIME if _time < CLOSE_TIME \
			else lerpf(BITE_DEPTH, BITE_REST, smoothstep(CLOSE_TIME, BITE_TIME, _time))
	path[-1] += Vector2.from_angle(angle) * depth
	_show_head(path[-1], angle, CLOSING if _time < CLOSE_TIME else BITING)
	_head_visible = HookLinePath.length_of(path) > HEAD_EYE
	var amplitude := RECOIL_WAVE * exp(-_time / RECOIL_DECAY) * sin(_time * TAU * RECOIL_RATE)
	return _rope_from_head(path, amplitude, false)


# the end of the rope slides from this node into his fists and back
func _gather(delta: float) -> void:
	var fist: Vector2 = fists.call(_fraction) if fists.is_valid() else Vector2.INF
	if fist.is_finite():
		_fist_at = _shown(fist)
	_in_fists = move_toward(_in_fists, float(fist.is_finite()), delta / GATHER_TIME)
	_end = Vector2.ZERO.lerp(_fist_at, _in_fists)


func _retracting() -> PackedVector2Array:
	var progress := _time / RETRACT_TIME
	if progress >= 1.0:
		_shape = Callable()
		return PackedVector2Array()
	var path := PackedVector2Array([_end])
	for i in range(1, _path.size()):
		path.append(_shown(_path[i]))
	var keep := HookLinePath.length_of(path) * (1.0 - progress * progress)
	path = HookLinePath.cut(path, keep)
	if path.size() < 2:
		return PackedVector2Array()
	_show_head(path[-1], (path[-1] - path[-2]).angle(), OPEN)
	_head_visible = keep > HEAD_EYE
	return _rope_from_head(path, WHIP_WAVE * sin(PI * progress), true)


func _show_head(tip: Vector2, angle: float, frame: int) -> void:
	_head_visible = true
	_head_tip = tip
	_head_angle = angle
	_head_frame = frame


# from the hook's eye back to the hand so the texture stays put at the hook while reeling
func _rope_from_head(path: PackedVector2Array, amplitude: float, travelling: bool) -> PackedVector2Array:
	var last := path.size() - 1
	var forward := Vector2.from_angle(_head_angle)
	var room := path[last].distance_to(path[last - 1])
	path[last] -= forward * minf(HEAD_EYE, room)
	var points := PackedVector2Array()
	points.append_array(HookLinePath.wavy(path[last], path[last - 1], amplitude, _time, travelling))
	for i in range(last - 2, -1, -1):
		points.append(path[i])
	return points


func _draw() -> void:
	if _puff_time >= 0.0:
		var frame := mini(int(_puff_time / PUFF_TIME * PUFF_FRAMES), PUFF_FRAMES - 1)
		draw_set_transform(_shown(_puff_at), _puff_normal.angle() + PI * 0.5)
		draw_texture_rect_region(PUFF_TEXTURE, Rect2(Vector2(-PUFF_SIZE.x * 0.5, 1.0 - PUFF_SIZE.y), PUFF_SIZE),
				Rect2(Vector2(frame * PUFF_SIZE.x, 0), PUFF_SIZE))
	if _head_visible:
		draw_set_transform(_head_tip, _head_angle)
		draw_texture_rect_region(HEAD_TEXTURE, Rect2(-HEAD_TIP, HEAD_SIZE), Rect2(Vector2(_head_frame * HEAD_SIZE.x, 0), HEAD_SIZE))
	draw_set_transform(Vector2.ZERO)
