class_name PlayerCamera
extends Camera2D

## px the view moves in one tick at most, a longer way is a respawn or a portal
const MAX_STEP := 32.0
## ticks after a cut in which nothing glides
const SETTLES := 3
## share of the picture beside the border he heads for where it no longer waits for the ground, the same above him, and seconds he may be off it
const NARROW := 0.12
const NARROW_ABOVE := 0.05
const ALOFT := 1.6

@export_range(1, 100.0) var base_smoothing_speed: float = 5.0
@export_range(1, 100.0) var max_smoothing_speed: float = 15.0
@export_range(1, 100.0) var velocity_threshold: float = 300.0

## the halls of a level that can turn over, there the camera follows by hand
var halls: HallMirror = null:
	set(value):
		halls = value
		_follow = null if value == null else CameraFollow.new(self, _player, value)
		_leave_to_engine(value == null)

var limits: CameraLimits

var _player: Player
var _hook: GrapplingHook
var _cut_at := -SETTLES
var _lead: CameraLead
var _follow: CameraFollow
# middle of the view without the lead
var _center := Vector2.ZERO

# view of the last two ticks, what a 120 hz display draws lies halfway between them
var _last_center := Vector2.ZERO
var _older_center := Vector2.ZERO
var _new_center := Vector2.ZERO

var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_left: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_player = get_parent() as Player
	_hook = _player.get_node("GrapplingHook")
	_lead = CameraLead.new(_player, _hook)
	limits = CameraLimits.new(self, _player)
	position_smoothing_speed = base_smoothing_speed
	_leave_to_engine(true)
	get_tree().physics_frame.connect(_on_tick_start)
	GameManager.level_loaded.connect(_lead.reset)
	GameManager.level_loaded.connect(limits.clear)


# ahead of every node, so the aim holds still for the whole tick
func _on_tick_start() -> void:
	if can_process():
		_older_center = _last_center
		_last_center = _new_center


## straight to the player, no glide from where it was
func cut() -> void:
	_cut_at = Engine.get_physics_frames()
	limits.settle()
	if _follow != null:
		_follow.cut()
	else:
		var smoothing := position_smoothing_enabled
		position_smoothing_enabled = false
		reset_physics_interpolation()
		reset_smoothing()
		force_update_scroll()
		position_smoothing_enabled = smoothing
	_new_center = get_screen_center_position()
	_last_center = _new_center
	_older_center = _new_center


## the hall turned over with him in this tick, the picture stays the same
func go_over() -> void:
	if _follow != null and _follow.turn():
		_flip_centers()


## stays on that point, it pans there and back
func rest_on(point: Vector2) -> void:
	_rest(true, point)


func follow() -> void:
	_rest(false, Vector2.ZERO)


## goes softly to that point and stays there
func pan_to(point: Vector2) -> void:
	_pan(rest_on.bind(point))


func pan_back() -> void:
	_pan(follow)


func _pan(turn: Callable) -> void:
	if _follow == null and not has_cut():
		limits.catch(turn)
		return
	turn.call()
	if _follow == null:
		cut()


func has_cut() -> bool:
	return Engine.get_physics_frames() - _cut_at < SETTLES


## not in a jump he has to aim, `aloft` is how long he has been off the ground
func may_go(aloft: float) -> bool:
	if aloft > ALOFT or _player.is_on_floor() or _hook.is_hooked() or has_cut():
		return true
	var away := (_player.global_position - _new_center) / half_view() * _player.velocity.sign()
	var is_rising := _player.velocity.y < 0.0
	return away.x > 1.0 - NARROW * 2.0 or away.y > 1.0 - (NARROW_ABOVE if is_rising else NARROW) * 2.0


func half_view() -> Vector2:
	return get_viewport_rect().size / zoom.abs() * 0.5


## of the view in the last tick, with its lead
func middle() -> Vector2:
	return _new_center


## px/s of the view
func drift() -> Vector2:
	return (_last_center - _older_center) * Engine.physics_ticks_per_second


func lead() -> Vector2:
	return _lead.offset


## where the engine sends the view in its next step
func next_target() -> Vector2:
	if top_level:
		return global_position
	var slack := half_view() * Vector2(drag_left_margin, drag_top_margin)
	return get_target_position().clamp(global_position - slack, global_position + slack)


func _rest(on: bool, place: Vector2) -> void:
	# the switch steps the view at once, so the place has to stand before it
	position = place
	top_level = on
	drag_horizontal_enabled = not on
	drag_vertical_enabled = not on


func shake(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0 or not GameOptions.screen_shake_enabled():
		return
	var remaining_strength := _shake_strength * (_shake_left / _shake_duration) if _shake_left > 0.0 else 0.0
	if strength < remaining_strength:
		return
	_shake_strength = strength
	_shake_duration = duration
	_shake_left = duration
	# the jitter moves the aim, so a replayed run needs the same one
	_shake_rng.seed = hash([strength, duration])


func shake_near(at: Vector2, strength: float, duration: float, reach: float) -> void:
	if _player.global_position.distance_to(at) <= reach:
		shake(strength, duration)


## the view goes ahead of the ground he rides on, to be called every tick
func ride(velocity: Vector2) -> void:
	_lead.ride = velocity


func stop_leading() -> void:
	_lead.stop()


## what the mouse points at, by the ticks since the drawn view depends on the frame rate
func mouse_world() -> Vector2:
	var from_center := get_viewport().get_mouse_position() - get_viewport_rect().size * 0.5
	return (_older_center + _last_center) * 0.5 + from_center / zoom


func _leave_to_engine(on: bool) -> void:
	position_smoothing_enabled = on
	drag_horizontal_enabled = on
	drag_vertical_enabled = on
	limit_enabled = on
	top_level = not on
	zoom = zoom.abs()
	position = Vector2.ZERO
	offset = Vector2.ZERO


func _shake_offset(delta: float) -> Vector2:
	if _shake_left <= 0.0:
		return Vector2.ZERO
	_shake_left = maxf(_shake_left - delta, 0.0)
	var amount := _shake_strength * (_shake_left / _shake_duration)
	return Vector2(_shake_rng.randf_range(-1.0, 1.0), _shake_rng.randf_range(-1.0, 1.0)) * amount


func _physics_process(delta: float) -> void:
	# before the new offset, which the engine may or may not have applied yet
	_new_center = get_screen_center_position()
	# with smooth motion the engine would also smooth on every parent move, twice per tick in all
	set_notify_transform(_follow != null or not is_physics_interpolated_and_enabled())
	_lead.update(delta, get_viewport_rect().size / zoom.abs(), Transform2D.IDENTITY if halls == null else halls.picture())
	if _follow == null:
		offset = _within_limits(_lead.offset) + _shake_offset(delta)
	var speed_ratio := clampf(_player.velocity.length() / velocity_threshold, 0.0, 1.0)
	if _player.velocity.y > 200:
		speed_ratio = clampf(speed_ratio * 1.5, 0.0, 1.0)
	position_smoothing_speed = lerpf(base_smoothing_speed, max_smoothing_speed, speed_ratio)
	if _follow != null:
		_step_by_hand(delta)


func _step_by_hand(delta: float) -> void:
	var over := zoom.y < 0.0
	_follow.step(_lead.offset, _shake_offset(delta), delta)
	if zoom.y < 0.0 != over:
		_flip_centers()


func _flip_centers() -> void:
	_new_center = halls.flip * _new_center
	_last_center = halls.flip * _last_center
	_older_center = halls.flip * _older_center


# the engine adds the offset after its limits, so a lead may only use the room left between the view and them
func _within_limits(lead: Vector2) -> Vector2:
	var center := get_screen_center_position() - offset
	# this lead is shown with the next step of the engine's own smoothing
	var next := center + (center - _center).limit_length(MAX_STEP)
	_center = center
	var half := get_viewport_rect().size / zoom * 0.5
	var back := Vector2(limit_left, limit_top) + half - center.min(next)
	var ahead := Vector2(limit_right, limit_bottom) - half - center.max(next)
	return lead.clamp(back.min(Vector2.ZERO), ahead.max(Vector2.ZERO))
