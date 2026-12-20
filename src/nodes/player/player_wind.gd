class_name PlayerWind
extends RefCounted

const SHELTERED: Array[StringName] = [&"SWINGING", &"GRAPPLING", &"DASH", &"SLAM_WINDUP", &"SLAM", &"SLAM_LAND"]
const FELT_AT := Vector2(0.0, -13.0)
const ACCEL_PER_LEAN := 2400.0
const MAX_LEAN := 0.2
const LEAN_SPEED := 1.2

## sideways speed the wind has built up in the air
var air_speed := 0.0

var _player: Player
var _leaning := false


func _init(player: Player) -> void:
	_player = player


## returns the push added to the velocity, after_move takes it back
func push(delta: float) -> float:
	var sprite := _player.animated_sprite_2d
	if _player.untouchable:
		reset()
		return 0.0
	if not ForceSource.any():
		if _leaning:
			_leaning = false
			sprite.rotation = 0.0
		air_speed = 0.0
		return 0.0
	var point := _player.global_position + FELT_AT
	var accel := ForceSource.total_at(point)
	_leaning = accel.x != 0.0 or sprite.rotation != 0.0
	sprite.rotation = move_toward(sprite.rotation, clampf(accel.x / ACCEL_PER_LEAN, -MAX_LEAN, MAX_LEAN), LEAN_SPEED * delta)
	var state := _player.fsm.current_state.state_name
	if _player.is_attached_to_rope or state in SHELTERED:
		air_speed = 0.0
		return 0.0
	if _player.is_on_floor():
		air_speed = 0.0
		var drift := WindZone.ground_drift(point, Input.get_axis("move_left", "move_right") != 0.0)
		_player.velocity.x += drift
		return drift
	var data := _player.movement_data
	var gliding := state == &"GLIDE"
	if gliding:
		accel *= data.glide_wind_scale
	_player.velocity.y += accel.y * delta
	if accel.x == 0.0:
		air_speed = move_toward(air_speed, 0.0, data.air_resistance * delta)
	else:
		air_speed += accel.x * delta
	if gliding:
		air_speed = clampf(air_speed, -data.glide_wind_speed, data.glide_wind_speed)
	_player.velocity.x += air_speed
	return air_speed


func reset() -> void:
	air_speed = 0.0
	_leaning = false
	_player.animated_sprite_2d.rotation = 0.0


func after_move(push_x: float) -> void:
	if push_x == 0.0:
		return
	if _player.is_on_wall():
		air_speed = 0.0
	else:
		_player.velocity.x -= push_x
