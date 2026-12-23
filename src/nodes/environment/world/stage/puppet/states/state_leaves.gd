extends FSMState

## seconds in which the strings stretch what has folded
const RISES := 0.12

var _time := 0.0
var _rises := 0.0
var _down := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_down = host.figure.folded()
	_rises = RISES if _down > 0.0 else 0.0
	if not host.is_held and _down == 0.0:
		host.figure.lose_will()
	_from = host.figure.cross
	host.carries_nobody()


func update(delta: float) -> void:
	_time += delta
	if _down > 0.0:
		host.is_held = true
		host.figure.fold(_down * maxf(1.0 - _time / RISES, 0.0))
		if _time < RISES:
			return
		_down = 0.0
		host.figure.lose_will()
		_from = host.figure.cross
	host.leave(_from, clampf((_time - _rises) / (host.goes_in - _rises), 0.0, 1.0))


func _transition() -> int:
	return states.AWAY if _time >= host.goes_in else states.NONE
