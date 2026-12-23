class_name PlayerAbilities
extends Node

signal changed
signal gained(def: AbilityDef)
## he needs it now
signal pointed_at(def: AbilityDef)
signal used(id: StringName)
signal dash_charge_changed(charged: bool)

const DASH: StringName = &"dash"
const GLIDE: StringName = &"glide"
const SLAM: StringName = &"slam"
const RECALL: StringName = &"recall"
const WARD: StringName = &"ward"

## what he wears is too heavy to jump with
var is_laden := false

var _flags: int = 0
# what he wears lends them, no save keeps them
var _lent: int = 0
var _suppressed: int = 0
var _dash_charged: bool = true
var _dash_buffer_left: float = 0.0
var _slam_buffer_left: float = 0.0
var _refill_block_left: float = 0.0
var _jump_pressed_ago: float = INF
var _jump_locked: bool = false

@onready var _player: Player = get_parent()


func _ready() -> void:
	AbilityInputs.register()
	_player.player_death.connect(_reset)
	_player.recall.charge_changed.connect(changed.emit.unbind(1))


func _physics_process(delta: float) -> void:
	_jump_locked = _jump_locked and Input.is_action_pressed("move_up")
	if not has_any():
		return
	var data := _player.movement_data
	if has(DASH):
		_dash_buffer_left = _buffered(_dash_buffer_left, AbilityInputs.DASH, data.dash_buffer, delta)
		_refill_block_left = maxf(_refill_block_left - delta, 0.0)
		if not _dash_charged and _refill_block_left == 0.0 and _player.is_on_floor():
			refill_dash()
	if has(SLAM):
		_slam_buffer_left = _buffered(_slam_buffer_left, AbilityInputs.SLAM, data.slam_buffer, delta)
	if has(GLIDE):
		_jump_pressed_ago = 0.0 if Input.is_action_just_pressed("move_up") else _jump_pressed_ago + delta


func granted_flags() -> int:
	return _flags


func set_all(flags: int) -> void:
	_flags = flags
	_reset()
	changed.emit()


func grant(flag: int) -> bool:
	if (_flags & flag) == flag:
		return false
	_flags |= flag
	changed.emit()
	gained.emit(AbilityCatalog.def_of_flag(flag))
	return true


func point_at(id: StringName) -> void:
	if has(id):
		pointed_at.emit(AbilityCatalog.def_of_flag(AbilityCatalog.flag(id)))


func lend(flags: int, on: bool) -> void:
	_lent = _lent | flags if on else _lent & ~flags
	changed.emit()


## what he wore or was handed stays in its level
func return_lent() -> void:
	_lent = 0
	is_laden = false
	changed.emit()


func has(id: StringName) -> bool:
	return _suppressed == 0 and ((_flags | _lent) & AbilityCatalog.flag(id)) != 0


## zones that switch every ability off count in and out, the hook, ropes and jumps are not abilities
func suppress(on: bool) -> void:
	var was := _suppressed > 0
	_suppressed = maxi(_suppressed + (1 if on else -1), 0)
	if was != (_suppressed > 0):
		changed.emit()


func is_charged(id: StringName) -> bool:
	if id == RECALL:
		return _player.recall.charged
	return id != DASH or _dash_charged


func has_any() -> bool:
	return (_flags | _lent) != 0


func is_dash_charged() -> bool:
	return _dash_charged


func pressed_state(states: Dictionary) -> int:
	if wants_dash():
		return states.DASH
	if wants_slam():
		return states.SLAM_WINDUP
	if wants_recall():
		return states.RECALL
	return states.NONE


func wants_dash() -> bool:
	return has(DASH) and _dash_charged and _dash_buffer_left > 0.0


func use_dash() -> void:
	var data := _player.movement_data
	_dash_buffer_left = 0.0
	_refill_block_left = data.dash_duration + data.dash_cooldown
	_set_dash_charged(false)
	used.emit(DASH)


func refill_dash() -> void:
	if has(DASH):
		_set_dash_charged(true)


func wants_recall() -> bool:
	if not has(RECALL) or not _player.recall.wants():
		return false
	if _player.recall.past_is_blocked():
		_player.recall.fizzle()
		return false
	return true


func wants_slam() -> bool:
	return has(SLAM) and _slam_buffer_left > 0.0 and not _player.is_on_floor()


func use_slam() -> void:
	_slam_buffer_left = 0.0
	used.emit(SLAM)


func wants_glide() -> bool:
	return has(GLIDE) and not _player.is_on_floor() and not _player.jump.can_coyote() \
			and _player.velocity.y >= 0.0 and Input.is_action_pressed("move_up")


# a jump pressed just before landing fires, a key held through the glide waits for a release
func land_from_glide() -> bool:
	if _jump_pressed_ago <= _player.movement_data.jump_buffer:
		return true
	_jump_locked = Input.is_action_pressed("move_up")
	return false


func is_jump_locked() -> bool:
	return _jump_locked or is_laden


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
