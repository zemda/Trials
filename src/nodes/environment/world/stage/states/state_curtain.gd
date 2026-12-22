extends FSMState

var _closed := 0.0
var _is_set_back := false


func _enter() -> void:
	_closed = 0.0
	_is_set_back = false
	host.curtain.fall()


func update(delta: float) -> void:
	if not host.curtain.is_closed():
		return
	if not _is_set_back:
		_is_set_back = true
		host.set_back()
	_closed += delta


func _transition() -> int:
	return states.TAKE if _closed >= host.closed_for else states.NONE


func _exit() -> void:
	host.curtain.rise()
	if _is_set_back:
		GameManager.enable_player_input()
