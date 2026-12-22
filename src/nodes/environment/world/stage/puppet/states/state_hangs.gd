extends FSMState
## Where it should stand there is nothing, so the strings have it.

const HANGS_FOR := 1.0
const DROPS := 14.0

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.figure.cross
	host.is_held = true
	host.figure.lose_will()
	host.carries_nobody()
	host.lost_floor.emit()


func update(delta: float) -> void:
	_time += delta
	host.figure.pull(_from + Vector2(0.0, DROPS * ease(minf(_time / 0.15, 1.0), 0.3)))


func _transition() -> int:
	return states.LEAVES if _time >= HANGS_FOR else states.NONE
