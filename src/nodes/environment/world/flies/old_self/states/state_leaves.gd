extends FSMState

const UP := Vector2(0.0, -420.0)
const TIME := 0.5

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.figure.cross
	host.figure.lose_will()


func update(delta: float) -> void:
	_time += delta
	host.figure.pull(_from + UP * (_time / TIME) * (_time / TIME))


func _transition() -> int:
	return states.AWAY if _time >= TIME else states.NONE
