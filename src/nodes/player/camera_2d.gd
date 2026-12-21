class_name PlayerCamera
extends Camera2D

## px the view moves in one tick at most, a longer way is a respawn or a portal
const MAX_STEP := 32.0

@export_range(1, 100.0) var base_smoothing_speed: float = 5.0
@export_range(1, 100.0) var max_smoothing_speed: float = 15.0
@export_range(1, 100.0) var velocity_threshold: float = 300.0

var _player: Player
var _lead: CameraLead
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
	_lead = CameraLead.new(_player, _player.get_node("GrapplingHook"))
	position_smoothing_enabled = true
	position_smoothing_speed = base_smoothing_speed
	drag_horizontal_enabled = true
	drag_vertical_enabled = true
	get_tree().physics_frame.connect(_on_tick_start)
	GameManager.level_loaded.connect(_lead.reset)


# ahead of every node, so the aim holds still for the whole tick
func _on_tick_start() -> void:
	if can_process():
		_older_center = _last_center
		_last_center = _new_center


## straight to the player, no glide from where it was
func cut() -> void:
	var smoothing := position_smoothing_enabled
	position_smoothing_enabled = false
	reset_physics_interpolation()
	reset_smoothing()
	force_update_scroll()
	_new_center = get_screen_center_position()
	_last_center = _new_center
	_older_center = _new_center
	position_smoothing_enabled = smoothing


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


func stop_leading() -> void:
	_lead.stop()


## what the mouse points at, by the ticks since the drawn view depends on the frame rate
func mouse_world() -> Vector2:
	var from_center := get_viewport().get_mouse_position() - get_viewport_rect().size * 0.5
	return (_older_center + _last_center) * 0.5 + from_center / zoom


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
	set_notify_transform(not is_physics_interpolated_and_enabled())
	_lead.update(delta, get_viewport_rect().size / zoom)
	offset = _within_limits(_lead.offset) + _shake_offset(delta)
	var speed_ratio := clampf(_player.velocity.length() / velocity_threshold, 0.0, 1.0)
	if _player.velocity.y > 200:
		speed_ratio = clampf(speed_ratio * 1.5, 0.0, 1.0)
	position_smoothing_speed = lerpf(base_smoothing_speed, max_smoothing_speed, speed_ratio)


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
