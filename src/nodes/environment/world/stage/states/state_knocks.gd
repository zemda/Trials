extends FSMState

var _count := 0
var _next := 0.0


func _enter() -> void:
	_count = 0
	_next = 0.0
	host.cast.is_ending = true


func update(delta: float) -> void:
	host.record()
	_next -= delta
	if _next <= 0.0 and _count < host.knocks:
		_count += 1
		_next = host.knock_every
		host.knocked.emit(_count)


func _transition() -> int:
	return states.CURTAIN if _count == host.knocks and _next <= 0.0 else states.NONE


func _exit() -> void:
	host.cast.is_ending = false
