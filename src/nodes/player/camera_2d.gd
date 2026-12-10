extends Camera2D

@export_range(1, 100.0) var teleport_threshold: float = 60.0
@export_range(1, 100.0) var base_smoothing_speed: float = 5.0
@export_range(1, 100.0) var max_smoothing_speed: float = 15.0 
@export_range(1, 100.0) var velocity_threshold: float = 300.0

var previous_parent_position: Vector2
var first_frame: bool = true

var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_left: float = 0.0
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = base_smoothing_speed
	
	drag_horizontal_enabled = true
	drag_vertical_enabled = true
	
	previous_parent_position = get_parent().global_position
	first_frame = true


## Adds a decaying random offset. Only `offset` is touched, so smoothing and
## limits keep working; a stronger shake in progress is not weakened.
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
		offset = Vector2.ZERO # exactly zero so the camera never drifts
		return
	var amount := _shake_strength * (_shake_left / _shake_duration)
	offset = Vector2(_shake_rng.randf_range(-1.0, 1.0), _shake_rng.randf_range(-1.0, 1.0)) * amount


func _physics_process(delta: float) -> void:
	_update_shake(delta)
	var current_position = get_parent().global_position
	
	if first_frame or current_position.distance_to(previous_parent_position) > teleport_threshold:
		position_smoothing_enabled = false
		
		await get_tree().process_frame
		position_smoothing_enabled = true
		
		first_frame = false
	
	var player_velocity = get_parent().velocity
	var speed_ratio = clamp(abs(player_velocity.length()) / velocity_threshold, 0.0, 1.0)
	
	if player_velocity.y > 200:
		speed_ratio = clamp(speed_ratio * 1.5, 0.0, 1.0)
	
	position_smoothing_speed = lerp(base_smoothing_speed, max_smoothing_speed, speed_ratio)
	previous_parent_position = current_position
