extends PlayerState

const BLINK_TICKS := 4
const BLINK_ALPHA := 0.2

var _ticks_left := 0
var _exit_velocity := Vector2.ZERO


func _enter() -> void:
	var trail := player.recall
	var from := player.global_position
	var to := trail.past_position()
	_exit_velocity = trail.past_velocity()
	player.update_sprite_flip(-1.0 if trail.past_flip() else 1.0)
	trail.spend(BLINK_TICKS)
	player.ability_visuals.recall_blink(from, to)
	player.teleport(to)
	player.velocity = Vector2.ZERO
	player.modulate.a = BLINK_ALPHA
	_ticks_left = BLINK_TICKS


func update(_delta: float) -> void:
	_ticks_left -= 1
	player.velocity = Vector2.ZERO


func _exit() -> void:
	player.modulate.a = 1.0
	player.velocity = _exit_velocity


func _transition() -> int:
	if _ticks_left > 0:
		return states.NONE
	return landed_state() if player.is_on_floor() else states.JUMP
