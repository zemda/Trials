extends FSMState

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.job = GameManager.saves.cut_tries()
	host.knocked.emit()


func update(delta: float) -> void:
	_time += delta


func _transition() -> int:
	if _time < host.knock or host.job != null and host.job.is_running():
		return states.NONE
	if host.job != null:
		host.tries.assign(host.job.finish())
	return states.OVER if host.tries.is_empty() else states.CALLS


func _exit() -> void:
	host.job = null
