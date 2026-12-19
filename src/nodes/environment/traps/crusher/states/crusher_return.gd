extends CrusherState

var _arrived: bool = false


func _enter() -> void:
	_arrived = false
	crusher.begin_return()


func update(_delta: float) -> void:
	_arrived = crusher.retract(ticks)


func _transition() -> int:
	if _arrived:
		return states.IDLE
	return states.NONE
