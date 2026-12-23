extends FSMState

var _part := 0.0


func _enter() -> void:
	_part = 0.0
	host.leapt.emit()


func update(delta: float) -> void:
	_part = minf(_part + delta / host.leap_takes, 1.0)
	host.back.position = Vector2(host.leaps_at + host.leap.x * _part, -4.0 * host.leap.y * _part * (1.0 - _part))


func _exit() -> void:
	if _part == 1.0:
		host.landed.emit()


func _transition() -> int:
	return states.RUNS if _part == 1.0 else states.NONE
