extends FSMState

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.figure.cross
	if not host.is_held:
		host.figure.lose_will()
	host.carries_nobody()


func update(delta: float) -> void:
	_time += delta
	host.leave(_from, minf(_time / host.goes_in, 1.0))


func _transition() -> int:
	return states.AWAY if _time >= host.goes_in else states.NONE
