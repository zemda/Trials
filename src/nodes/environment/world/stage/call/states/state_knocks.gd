extends FSMState

const KNOCKS := 3
const EVERY := 0.18
## s over which his tries are hung up
const HANGS_IN := 0.5

var _time := 0.0
var _at_once := 0
var _count := 0


func _enter() -> void:
	_time = 0.0
	_at_once = 0
	_count = 0
	host.job = GameManager.saves.cut_tries()


func update(delta: float) -> void:
	_time += delta
	if _count < KNOCKS and _time > _count * EVERY:
		_count += 1
		host.knocked.emit()
	if host.job != null:
		if not host.job.is_running():
			_take_tries(delta)
		return
	for i in _at_once:
		if not host.crowd.is_prepared():
			host.crowd.prepare_next()


func _transition() -> int:
	if _time < host.knock or host.job != null or _at_once > 0 and not host.crowd.is_prepared():
		return states.NONE
	return states.CALLS if _at_once > 0 else states.BOWS


func _take_tries(delta: float) -> void:
	host.tries.assign(host.job.finish())
	host.job = null
	if not host.tries.is_empty():
		_at_once = ceili(host.tries.size() * 2.0 * delta / HANGS_IN)
		host.crowd.prepare(host.tries)


func _exit() -> void:
	host.job = null
