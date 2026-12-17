class_name HookLine
extends Node2D

enum Phase { NONE, FLYING, ATTACHED, RETRACTING }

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
const SEGMENT := 6.0
const WAVE_LENGTH := 34.0
const WAVE_SPEED := 28.0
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
const WHIP_WAVE := 2.5
const FRONT := 2

var _phase := Phase.NONE
var _time := 0.0
var _anchor: Node2D = null
var _anchor_before_tick := Vector2.ZERO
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

@onready var _hook: Node2D = get_parent()
@onready var _rope: Line2D = $Rope


func _ready() -> void:
	get_tree().physics_frame.connect(_remember_anchor)
	set_process(false)
	_rope.visible = false


func is_drawing() -> bool:
	return _phase != Phase.NONE or _puff_time >= 0.0


func shot(anchor: Node2D, direction: Vector2) -> void:
	_anchor = anchor
	_anchor_before_tick = anchor.global_position
	_flight_direction = direction
	_begin(Phase.FLYING)


func attached() -> void:
	if _phase != Phase.FLYING:
		_flight_direction = Vector2.ZERO
	_begin(Phase.ATTACHED)


func missed(at: Vector2, normal: Vector2) -> void:
	if normal != Vector2.ZERO:
		_puff_at = at
		_puff_normal = normal
		_puff_time = 0.0
	retract()


func retract() -> void:
	if _phase == Phase.FLYING and is_instance_valid(_anchor):
		_path = [_hook.global_position, _anchor.global_position]
	elif _phase == Phase.ATTACHED and _hook.get_rope_points().size() >= 2:
		_path.assign(_hook.get_rope_points())
	else:
		return
	_anchor = null
	_begin(Phase.RETRACTING)


func anchor_lost() -> void:
	if _phase == Phase.FLYING or _phase == Phase.ATTACHED:
		clear()


func clear() -> void:
	_phase = Phase.NONE
	_anchor = null
	_puff_time = -1.0
	_head_visible = false
	_rope.visible = false
	queue_redraw()


## The player was moved: what is left in the old place is not drawn from the new one.
func drop_leftovers() -> void:
	if _phase == Phase.RETRACTING:
		_phase = Phase.NONE
	_puff_time = -1.0


func _begin(phase: Phase) -> void:
	_phase = phase
	_time = 0.0
	z_index = FRONT if phase == Phase.ATTACHED else 0
	_rope.z_index = -z_index
	set_process(true)


func _remember_anchor() -> void:
	if is_instance_valid(_anchor):
		_anchor_before_tick = _anchor.global_position


func _process(delta: float) -> void:
	_time += delta
	if _puff_time >= 0.0:
		_puff_time += delta
		if _puff_time >= PUFF_TIME:
			_puff_time = -1.0
	_update_view()
	_head_visible = false
	var points := PackedVector2Array()
	match _phase:
		Phase.FLYING:
			points = _flying()
		Phase.ATTACHED:
			points = _attached()
		Phase.RETRACTING:
			points = _retracting()
	_rope.points = points
	_rope.visible = points.size() >= 2
	queue_redraw()
	if not is_drawing():
		set_process(false)


func _update_view() -> void:
	var interpolated := _hook.is_physics_interpolated_and_enabled()
	_fraction = Engine.get_physics_interpolation_fraction() if interpolated else 1.0
	_shift = Vector2.ZERO
	if interpolated:
		_shift = _hook.global_position - _hook._origin_before_tick.lerp(_hook.global_position, _fraction)


## Where a point fixed in the world is drawn, in this node's space, while the player is drawn between ticks.
func _shown(world: Vector2) -> Vector2:
	return to_local(world) + _shift


func _flying() -> PackedVector2Array:
	if not is_instance_valid(_anchor):
		_phase = Phase.NONE
		return PackedVector2Array()
	var tip := _shown(_anchor_before_tick.lerp(_anchor.global_position, _fraction))
	_show_head(tip, _flight_direction.angle(), OPEN)
	var amplitude := THROW_WAVE * exp(-_time / THROW_DECAY)
	return _rope_from_head(PackedVector2Array([Vector2.ZERO, tip]), amplitude, true)


func _attached() -> PackedVector2Array:
	var world: PackedVector2Array = _hook.get_rope_points()
	if world.size() < 2:
		return PackedVector2Array()
	var path := PackedVector2Array([Vector2.ZERO])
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
	var amplitude := RECOIL_WAVE * exp(-_time / RECOIL_DECAY) * sin(_time * TAU * RECOIL_RATE)
	return _rope_from_head(path, amplitude, false)


func _retracting() -> PackedVector2Array:
	var progress := _time / RETRACT_TIME
	if progress >= 1.0:
		_phase = Phase.NONE
		return PackedVector2Array()
	var path := PackedVector2Array([Vector2.ZERO])
	for i in range(1, _path.size()):
		path.append(_shown(_path[i]))
	var keep := _length(path) * (1.0 - progress * progress)
	path = _cut(path, keep)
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


## Rope points from the hook's eye back to the hand, so the texture stays put at the hook while the hand reels in.
func _rope_from_head(path: PackedVector2Array, amplitude: float, travelling: bool) -> PackedVector2Array:
	var last := path.size() - 1
	var forward := Vector2.from_angle(_head_angle)
	var room := path[last].distance_to(path[last - 1])
	path[last] -= forward * minf(HEAD_EYE, room)
	var points := PackedVector2Array()
	points.append_array(_wavy(path[last], path[last - 1], amplitude, travelling))
	for i in range(last - 2, -1, -1):
		points.append(path[i])
	return points


func _wavy(from: Vector2, to: Vector2, amplitude: float, travelling: bool) -> PackedVector2Array:
	var length := from.distance_to(to)
	var points := PackedVector2Array([from])
	if absf(amplitude) >= 0.05 and length > SEGMENT:
		var across := (to - from).orthogonal() / length
		var steps := ceili(length / SEGMENT)
		for i in range(1, steps):
			var u := float(i) / steps
			var wave := sin(TAU * (1.0 - u) * length / WAVE_LENGTH - _time * WAVE_SPEED) if travelling else 1.0
			points.append(from.lerp(to, u) + across * amplitude * sin(PI * u) * wave)
	points.append(to)
	return points


func _length(path: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


func _cut(path: PackedVector2Array, keep: float) -> PackedVector2Array:
	var points := PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var piece := path[i - 1].distance_to(path[i])
		if piece >= keep:
			if keep > 0.0:
				points.append(path[i - 1].move_toward(path[i], keep))
			return points
		keep -= piece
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
