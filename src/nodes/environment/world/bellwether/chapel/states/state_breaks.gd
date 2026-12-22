extends ChapelState

const SWAYS := 1.5
const TOLLS_AGAIN := 1.3

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	chapel.jolt()


func update(delta: float) -> void:
	chapel.gait.stand(delta)
	if _time < TOLLS_AGAIN and _time + delta >= TOLLS_AGAIN:
		chapel.toll()
	_time += delta


func _transition() -> int:
	return states.WALKS if _time >= SWAYS else states.NONE
