class_name GhostHook
extends Node2D
## the hook of a recording: the line of the live one, thrown and held by what was recorded

const LINE := preload("res://nodes/grappling_hook/hook_line.tscn")

var _line: HookLine = LINE.instantiate()
var _head := Node2D.new()
var _bends: RopeBends
var _state := MotionInput.Hook.NONE
var _hand := Vector2.INF
var _hand_before := Vector2.ZERO
var _head_at := Vector2.ZERO
var _head_before := Vector2.ZERO


func _init(wrap_mask: int) -> void:
	_bends = RopeBends.new(wrap_mask)


func _ready() -> void:
	add_child(_head)
	add_child(_line)
	_line.held_path = path
	_line.drive()


func path() -> PackedVector2Array:
	var points := PackedVector2Array([_line.global_position])
	var corners := _bends.points()
	for i in range(corners.size() - 1, -1, -1):
		points.append(corners[i])
	points.append(_head.global_position)
	return points


func clear() -> void:
	_state = MotionInput.Hook.NONE
	_hand = Vector2.INF
	_bends.clear()
	_line.clear()


func step(now: MotionInput.Hook, hand: Vector2, head: Vector2, delta: float) -> void:
	# put elsewhere, no line across the way there
	if _hand.is_finite() and _hand.distance_to(hand) > RecordedTrack.JUMP:
		clear()
	_hand_before = _hand if _hand.is_finite() else hand
	_hand = hand
	_head_before = _head_at if _state != MotionInput.Hook.NONE else hand
	_head_at = head
	if now != _state:
		_turn_to(now)
	if now == MotionInput.Hook.ATTACHED:
		_bends.update(get_world_2d().direct_space_state, head, _hand_before, hand, INF)
	if _line.is_drawing():
		_line.advance(delta)


func show_between(fraction: float) -> void:
	if not _line.is_drawing():
		return
	_line.global_position = _hand_before.lerp(_hand, fraction)
	_head.global_position = _head_before.lerp(_head_at, fraction)
	_line.advance(0.0)


func _turn_to(now: MotionInput.Hook) -> void:
	_line.global_position = _hand
	_head.global_position = _head_at
	match now:
		MotionInput.Hook.FLYING:
			_line.shot(_head, _hand.direction_to(_head_at))
		MotionInput.Hook.ATTACHED:
			_line.attached()
		MotionInput.Hook.NONE:
			_line.retract()
	_state = now
	_bends.clear()
