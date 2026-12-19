class_name PlayerAbilities
extends Node

signal changed
signal gained(ability: Ability)
signal dash_charge_changed(charged: bool)

enum Ability { DASH = 1, GLIDE = 2, SLAM = 4 }

var _flags: int = 0
var _dash_charged: bool = true
var _dash_buffer_left: float = 0.0
var _slam_buffer_left: float = 0.0
var _refill_block_left: float = 0.0
var _jump_pressed_ago: float = INF
var _jump_locked: bool = false

@onready var _player: Player = get_parent()


static func display_name(ability: Ability) -> String:
	return String(Ability.find_key(ability)).capitalize()


## "dash, slam" as flags, -1 for an unknown name
static func flags_from(names: String) -> int:
	var flags := 0
	for word in names.split(",", false):
		var key := word.strip_edges().to_upper()
		if not Ability.has(key):
			return -1
		flags |= Ability[key]
	return flags


func _ready() -> void:
	AbilityInputs.register()
	_player.player_death.connect(_reset)


func _physics_process(delta: float) -> void:
	if _flags == 0:
		return
	var data := _player.movement_data
	if has(Ability.DASH):
		_dash_buffer_left = _buffered(_dash_buffer_left, AbilityInputs.DASH, data.dash_buffer, delta)
		_refill_block_left = maxf(_refill_block_left - delta, 0.0)
		if not _dash_charged and _refill_block_left == 0.0 and _player.is_on_floor():
			refill_dash()
	if has(Ability.SLAM):
		_slam_buffer_left = _buffered(_slam_buffer_left, AbilityInputs.SLAM, data.slam_buffer, delta)
	if has(Ability.GLIDE):
		_jump_pressed_ago = 0.0 if Input.is_action_just_pressed("move_up") else _jump_pressed_ago + delta
		_jump_locked = _jump_locked and Input.is_action_pressed("move_up")


func set_all(flags: int) -> void:
	_flags = flags
	_reset()
	changed.emit()


func grant(ability: Ability) -> bool:
	if has(ability):
		return false
	_flags |= ability
	changed.emit()
	gained.emit(ability)
	return true


func has(ability: Ability) -> bool:
	return (_flags & ability) != 0


func has_any() -> bool:
	return _flags != 0


func is_dash_charged() -> bool:
	return _dash_charged


func pressed_state(states: Dictionary) -> int:
	if wants_dash():
		return states.DASH
	if wants_slam():
		return states.SLAM_WINDUP
	return states.NONE


func wants_dash() -> bool:
	return has(Ability.DASH) and _dash_charged and _dash_buffer_left > 0.0


func use_dash() -> void:
	var data := _player.movement_data
	_dash_buffer_left = 0.0
	_refill_block_left = data.dash_duration + data.dash_cooldown
	_set_dash_charged(false)


func refill_dash() -> void:
	if has(Ability.DASH):
		_set_dash_charged(true)


func wants_slam() -> bool:
	return has(Ability.SLAM) and _slam_buffer_left > 0.0 and not _player.is_on_floor()


func use_slam() -> void:
	_slam_buffer_left = 0.0


func wants_glide() -> bool:
	return has(Ability.GLIDE) and not _player.is_on_floor() and not _player.jump.can_coyote() \
			and _player.velocity.y >= 0.0 and Input.is_action_pressed("move_up")


# a jump pressed just before landing fires, a key held through the glide waits for a release
func land_from_glide() -> bool:
	if _jump_pressed_ago <= _player.movement_data.jump_buffer:
		return true
	_jump_locked = Input.is_action_pressed("move_up")
	return false


func is_jump_locked() -> bool:
	return _jump_locked


func _buffered(left: float, action: StringName, window: float, delta: float) -> float:
	return window if Input.is_action_just_pressed(action) else maxf(left - delta, 0.0)


func _reset() -> void:
	_dash_buffer_left = 0.0
	_slam_buffer_left = 0.0
	_refill_block_left = 0.0
	_jump_pressed_ago = INF
	_jump_locked = false
	_set_dash_charged(true)


func _set_dash_charged(value: bool) -> void:
	if _dash_charged == value:
		return
	_dash_charged = value
	dash_charge_changed.emit(value)
