extends FSMState
## The first time: three knocks, then the curtain goes up.

var _count := 0
var _next := 0.0


func _enter() -> void:
	_count = 0
	_next = 0.35
	host.begin_take()


func update(delta: float) -> void:
	host.record()
	_next -= delta
	if _next <= 0.0 and _count < host.knocks:
		_count += 1
		_next = host.knock_every * 1.5
		host.knocked.emit(_count)


func _transition() -> int:
	return states.TAKE if _count == host.knocks and _next <= 0.0 else states.NONE


func _exit() -> void:
	host.curtain.rise()
