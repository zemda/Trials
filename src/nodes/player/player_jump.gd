class_name PlayerJump
extends RefCounted

const NO_COYOTE: Array[StringName] = [&"GRAPPLING", &"SWINGING", &"DASH", &"SLAM_WINDUP", &"SLAM"]
## px within which two touches of a wall facing one way are the same wall
const SAME_WALL := 8.0

## set by a spring until the player falls again, a released key can't cut that rise short
var launched := false
var wall_normal := Vector2.ZERO

var _player: Player
var _coyote_left := 0.0
var _wall_grace_left := 0.0
var _was_on_wall := false
var _wall_x := 0.0
## side of the wall already jumped off, 0 when none
var _spent_side := 0.0
var _spent_x := 0.0


func _init(player: Player) -> void:
	_player = player


func wants() -> bool:
	return Input.is_action_pressed("move_up") and not _player.abilities.is_jump_locked()


func can_coyote() -> bool:
	return _coyote_left > 0.0


func from_ground() -> void:
	if launched:
		return
	var data := _player.movement_data
	if _player.is_on_floor() or can_coyote():
		if wants():
			_player.play_jump_sound()
			_player.velocity.y = data.jump_velocity
			_coyote_left = 0.0
			_player.jumped.emit()
	elif Input.is_action_just_released("move_up") and _player.velocity.y < data.jump_velocity / 2:
		_player.velocity.y = data.jump_velocity / 2.0


func from_wall() -> bool:
	var in_grace := _wall_grace_left > 0.0
	if not _player.is_on_wall_only() and not in_grace:
		return false
	var normal := wall_normal if in_grace else _player.get_wall_normal()
	var pressed := 0.0
	if Input.is_action_just_pressed("move_left"):
		pressed = -1.0
	elif Input.is_action_just_pressed("move_right"):
		pressed = 1.0
	if pressed == 0.0 or (in_grace and pressed != signf(normal.x)):
		return false

	_was_on_wall = false
	_wall_grace_left = 0.0
	var data := _player.movement_data
	_player.velocity.x = normal.x * data.speed / 1.7 # tweak this rng nums for better wall-jumps
	var up := Input.is_action_pressed("move_up")
	# a spent wall only pushes off
	if (up or Input.is_action_pressed("move_down")) and spend_wall(normal):
		_player.velocity.y = data.jump_velocity * (0.7 if up else 0.35)
		if up:
			_player.jumped.emit()
			_player.play_jump_sound()
	return true


## false when this wall already gave its height
func spend_wall(normal: Vector2) -> bool:
	if _spent_side != 0.0:
		return false
	_spent_side = signf(normal.x)
	_spent_x = _wall_x
	return true


func forget_wall() -> void:
	_spent_side = 0.0


func launch() -> void:
	forget_wall()
	launched = true
	_coyote_left = 0.0


func after_move(delta: float) -> void:
	if launched and _player.velocity.y >= 0.0:
		launched = false
	_track_wall(delta)
	_track_coyote(delta)


func reset() -> void:
	launched = false
	_coyote_left = 0.0
	_wall_grace_left = 0.0
	_was_on_wall = false
	forget_wall()


func _track_wall(delta: float) -> void:
	# a grace started this tick only counts down from the next one
	var counting := _wall_grace_left > 0.0
	var on_wall := _player.is_on_wall_only()
	if _player.is_on_floor() or _player.is_attached_to_rope or _player.is_hooked():
		forget_wall()
	if on_wall:
		wall_normal = _player.get_wall_normal()
		_wall_x = _player.global_position.x
		if signf(wall_normal.x) != _spent_side or absf(_wall_x - _spent_x) > SAME_WALL:
			forget_wall()
	elif _was_on_wall and not _player.is_on_floor():
		_wall_grace_left = _player.movement_data.wall_jump_grace
	_was_on_wall = on_wall
	if counting:
		_wall_grace_left -= delta


# only walking off an edge grants it, so it never adds a second jump or boost
func _track_coyote(delta: float) -> void:
	if _player.is_on_floor():
		_coyote_left = _player.movement_data.coyote_time
	elif _player.velocity.y < 0.0 or _player.is_in_knockback() \
			or _player.fsm.current_state.state_name in NO_COYOTE:
		_coyote_left = 0.0
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)
