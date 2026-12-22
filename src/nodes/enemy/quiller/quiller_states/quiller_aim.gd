class_name QuillerAim
extends FSMState

const CHEST := Vector2(0.0, -16.0)

var _ticks := 0
var _total := 1
var _lock_at := 0


func _enter() -> void:
	_ticks = 0
	_total = host.ticks_of(host.aim_time)
	_lock_at = _total - host.ticks_of(host.lock_time)
	_track()


func _exit() -> void:
	host.aim_line.clear()


func update(_delta: float) -> void:
	_ticks += 1
	if is_locked():
		host.aim_line.show_line(host.muzzle(), host.aim_direction)
	else:
		_track()


func progress() -> float:
	return clampf(float(_ticks) / _total, 0.0, 1.0)


func is_locked() -> bool:
	return _ticks >= _lock_at


func _transition() -> int:
	if _ticks >= _total:
		return states.FIRE
	if not is_locked() and not host.sees_target():
		return states.WATCH
	return states.NONE


func _track() -> void:
	var player: Player = host.get_player()
	if player == null:
		return
	host.aim_direction = (player.global_position + CHEST - host.muzzle()).normalized()
	host.face(player.global_position)
