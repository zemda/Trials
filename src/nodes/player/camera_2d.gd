class_name PlayerCamera
extends Camera2D

@export_range(1, 100.0) var base_smoothing_speed: float = 5.0
@export_range(1, 100.0) var max_smoothing_speed: float = 15.0
@export_range(1, 100.0) var velocity_threshold: float = 300.0

var _player: Player

var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_left: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_player = get_parent() as Player
	position_smoothing_enabled = true
	position_smoothing_speed = base_smoothing_speed
	drag_horizontal_enabled = true
	drag_vertical_enabled = true


func shake(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0 or not GameOptions.screen_shake_enabled():
		return
	var remaining_strength := _shake_strength * (_shake_left / _shake_duration) if _shake_left > 0.0 else 0.0
	if strength < remaining_strength:
		return
	_shake_strength = strength
	_shake_duration = duration
	_shake_left = duration


func _update_shake(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left -= delta
	if _shake_left <= 0.0:
		_shake_left = 0.0
		offset = Vector2.ZERO
		return
	var amount := _shake_strength * (_shake_left / _shake_duration)
	offset = Vector2(_shake_rng.randf_range(-1.0, 1.0), _shake_rng.randf_range(-1.0, 1.0)) * amount


func _physics_process(delta: float) -> void:
	# with smooth motion the engine would also smooth on every parent move, twice per tick in all
	set_notify_transform(not is_physics_interpolated_and_enabled())
	_update_shake(delta)
	var speed_ratio := clampf(_player.velocity.length() / velocity_threshold, 0.0, 1.0)
	if _player.velocity.y > 200:
		speed_ratio = clampf(speed_ratio * 1.5, 0.0, 1.0)
	position_smoothing_speed = lerpf(base_smoothing_speed, max_smoothing_speed, speed_ratio)
