class_name CameraFollow
extends RefCounted
## The dead zone, smoothing and limits of the engine's camera for a level whose picture can hang upside down.
## Under a flipped zoom the engine's own dead zone snaps to one edge and its limits let go.

## from the limits of one frame to those of the next, per second and in px per second at most
const FRAME_GLIDE := 5.0
const FRAME_PAN := 900.0

var _camera: Camera2D
var _player: Player
var _halls: HallMirror

# all in the upright hall
var _frame := Rect2()
var _aim := Vector2.INF
var _at := Vector2.ZERO
var _shown := Vector2.ZERO
var _low := Vector2.ZERO
var _high := Vector2.ZERO


func _init(camera: Camera2D, player: Player, halls: HallMirror) -> void:
	_camera = camera
	_player = player
	_halls = halls


func cut() -> void:
	_aim = _target()
	_at = _aim
	_low = Vector2.INF
	_reach_limits(0.0)
	_shown = _at.clamp(_low, _high)
	_look_through(_halls.over)


func step(lead: Vector2, shake: Vector2, delta: float) -> void:
	if not _aim.is_finite() or _is_elsewhere():
		cut()
	var ease_in := _camera.position_smoothing_speed * delta
	var slack := _half_view() * Vector2(_camera.drag_left_margin, _camera.drag_top_margin)
	var target := _target()
	_aim = _aim.clamp(target - slack, target + slack)
	_at += (_aim - _at) * ease_in
	_reach_limits(delta)
	if _camera.zoom.y < 0.0 != _halls.over:
		_look_through(_halls.over)
	_shown = (_at.clamp(_low, _high) + lead).clamp(_low, _high) + shake
	_camera.global_position = _halls.picture() * _shown


# from the last tick on, so nothing in the picture moves between the two
func _look_through(over: bool) -> void:
	_camera.zoom.y = -absf(_camera.zoom.y) if over else absf(_camera.zoom.y)
	_camera.global_position = _halls.picture() * _shown
	_camera.reset_physics_interpolation()
	_camera.force_update_scroll()


# where the feet of an upright player with this body would be
func _target() -> Vector2:
	var middle := _player.body_rect().get_center()
	return _halls.picture() * middle + _player.global_position - middle


func _half_view() -> Vector2:
	return _camera.get_viewport_rect().size / _camera.zoom.abs() * 0.5


# he came back at a flag in another frame, too far to pan there
func _is_elsewhere() -> bool:
	var target := _target()
	return _halls.frame_at(target) != _frame and not Rect2(_shown - _half_view(), _half_view() * 2.0).has_point(target)


func _reach_limits(delta: float) -> void:
	_frame = _halls.frame_at(_target())
	var frame := _frame
	if not frame.has_area():
		frame = Rect2(_camera.limit_left, _camera.limit_top, _camera.limit_right - _camera.limit_left, _camera.limit_bottom - _camera.limit_top)
	var low := frame.position + _half_view()
	var high := frame.end - _half_view()
	var middle := (low + high) * 0.5
	low = low.min(middle)
	high = high.max(middle)
	if not _low.is_finite():
		_low = low
		_high = high
		return
	var pan := FRAME_PAN * delta
	_low += ((low - _low) * FRAME_GLIDE * delta).clampf(-pan, pan)
	_high += ((high - _high) * FRAME_GLIDE * delta).clampf(-pan, pan)
