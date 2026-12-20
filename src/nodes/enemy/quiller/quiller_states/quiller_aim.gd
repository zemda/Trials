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
	host.sprite.play(&"aim")
	host.cue.begin(host.sprite)
	_track()


func _exit() -> void:
	host.cue.end()
	host.aim_line.clear()
	host.sprite.play(&"idle")


func update(_delta: float) -> void:
	_ticks += 1
	if not _locked():
		_track()
	var progress := float(_ticks) / _total
	host.cue.show_progress(progress, host.aim_direction)
	if _locked():
		host.aim_line.show_line(host.muzzle(), host.aim_direction, float(_ticks - _lock_at) / (_total - _lock_at))


func _transition() -> int:
	if _ticks >= _total:
		return states.FIRE
	if not _locked() and not host.sees_target():
		return states.WATCH
	return states.NONE


func _locked() -> bool:
	return _ticks >= _lock_at


func _track() -> void:
	var player: Player = host.get_player()
	if player == null:
		return
	host.aim_direction = (player.global_position + CHEST - host.muzzle()).normalized()
	host.face(player.global_position)
