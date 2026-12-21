class_name PlayerCamera
extends Camera2D

@export_range(1, 100.0) var base_smoothing_speed: float = 5.0
@export_range(1, 100.0) var max_smoothing_speed: float = 15.0
@export_range(1, 100.0) var velocity_threshold: float = 300.0

var _player: Player
var _lead: CameraLead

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


## straight to the player, no glide from where it was
func cut() -> void:
	var smoothing := position_smoothing_enabled
	position_smoothing_enabled = false
	reset_physics_interpolation()
	reset_smoothing()
	force_update_scroll()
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


func _shake_offset(delta: float) -> Vector2:
	if _shake_left <= 0.0:
		return Vector2.ZERO
	_shake_left = maxf(_shake_left - delta, 0.0)
	var amount := _shake_strength * (_shake_left / _shake_duration)
	return Vector2(_shake_rng.randf_range(-1.0, 1.0), _shake_rng.randf_range(-1.0, 1.0)) * amount


func _physics_process(delta: float) -> void:
	# with smooth motion the engine would also smooth on every parent move, twice per tick in all
	set_notify_transform(not is_physics_interpolated_and_enabled())
	_lead.update(delta, get_viewport_rect().size / zoom)
	offset = _lead.offset + _shake_offset(delta)
	var speed_ratio := clampf(_player.velocity.length() / velocity_threshold, 0.0, 1.0)
	if _player.velocity.y > 200:
		speed_ratio = clampf(speed_ratio * 1.5, 0.0, 1.0)
	position_smoothing_speed = lerpf(base_smoothing_speed, max_smoothing_speed, speed_ratio)
