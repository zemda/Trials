class_name HallCamera
extends CameraFollower
## The dead zone, smoothing and limits of the engine's camera for a level whose picture can hang upside down.
## Under a flipped zoom the engine's own dead zone snaps to one edge and its limits let go.

## px he may step out of a frame before the picture cuts to one that does not touch it
const LINGER := 32.0
## px outside the picture he may be and it still pans to a frame that touches
const REACH := 64.0
## px between two frames that still touch, a frame ends before the outline of the outermost tiles
const TOUCH := 8.0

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
# from one frame to the next
var _glide := CameraGlide.new()
var _goal := Vector2.ZERO
var _place := Vector2.ZERO
var _drift := Vector2.ZERO


func _init(camera: Camera2D, player: Player, halls: HallMirror) -> void:
	_camera = camera
	_player = player
	_halls = halls


func cut() -> void:
	_aim = _target()
	_at = _aim
	_frame = Rect2()
	_glide.stop()
	_reach_limits()
	_shown = _at.clamp(_low, _high)
	_place = _shown
	_drift = Vector2.ZERO
	_look_through(_halls.over)


func step(lead: Vector2, shake: Vector2, delta: float) -> void:
	if not _aim.is_finite() or _is_elsewhere():
		cut()
	var ease_in := _camera.position_smoothing_speed * delta
	var slack := _half_view() * Vector2(_camera.drag_left_margin, _camera.drag_top_margin)
	var target := _target()
	_aim = _aim.clamp(target - slack, target + slack)
	# thrown faster than it can follow he would leave the picture
	var him := _him()
	var reach := _reach()
	_at = (_at + (_aim - _at) * ease_in).clamp(him - reach, him + reach)
	if _reach_limits():
		_goal = Vector2.INF
		if _glide.is_going():
			_glide.turn()
		else:
			_glide.start(_place, _drift)
	turn()
	_follow(lead, delta)
	_shown = _place + shake
	_camera.global_position = _halls.picture() * _shown


func _follow(lead: Vector2, delta: float) -> void:
	var goal := (_at.clamp(_low, _high) + lead).clamp(_low, _high)
	var before := _place
	_place = goal
	if _glide.is_going():
		var drift := (goal - _goal) / delta if _goal.is_finite() else Vector2.ZERO
		_glide.step(goal, drift, _him(), _halls.picture().basis_xform(_player.velocity), _half_view(), delta)
		_place = _glide.at
	_goal = goal
	_drift = (_place - before) / delta


func picture() -> Transform2D:
	return _halls.picture()


func flip() -> Transform2D:
	return _halls.flip


func turn() -> bool:
	if _camera.zoom.y < 0.0 == _halls.over:
		return false
	_look_through(_halls.over)
	return true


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


# he came back at a flag in another frame, too far to pan there, or rock lies between the two
func _is_elsewhere() -> bool:
	var target := _target()
	var frame := _frame_at(target)
	return frame != _frame and not (_touches(frame) and _is_in_view(target, REACH))


func _touches(frame: Rect2) -> bool:
	return not frame.has_area() or not _frame.has_area() or frame.grow(TOUCH).intersects(_frame)


func _is_in_view(target: Vector2, margin := 0.0) -> bool:
	return Rect2(_shown - _half_view(), _half_view() * 2.0).grow(margin).has_point(target)


# in a gap between two frames the last one stays while it shows all of him
func _shows_him() -> bool:
	return Rect2(_shown - _half_view(), _half_view() * 2.0).encloses(_halls.picture() * _player.body_rect())


# a few steps back through a door do not cut
func _frame_at(target: Vector2) -> Rect2:
	var frame := _halls.frame_at(target)
	if not frame.has_area():
		return _frame if _shows_him() else frame
	if not _touches(frame) and _frame.grow(LINGER).has_point(target) and _is_in_view(target):
		return _frame
	return frame


# true when it is another frame than before
func _reach_limits() -> bool:
	var frame := _frame_at(_target())
	var is_new := frame != _frame
	_frame = frame
	if not frame.has_area():
		frame = Rect2(_camera.limit_left, _camera.limit_top, _camera.limit_right - _camera.limit_left, _camera.limit_bottom - _camera.limit_top)
	_low = frame.position + _half_view()
	_high = frame.end - _half_view()
	var middle := (_low + _high) * 0.5
	_low = _low.min(middle)
	_high = _high.max(middle)
	return is_new


func _him() -> Vector2:
	return _halls.picture() * _player.body_rect().get_center()


# how far from the middle of the picture his middle may be and all of him is in it
func _reach() -> Vector2:
	return _half_view() - _player.body_rect().size
