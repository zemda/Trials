extends FSMState

var _stood := 0.0


func _enter() -> void:
	_stood = 0.0


func update(delta: float) -> void:
	_stood += delta
	host.show_sample()


func _transition() -> int:
	if host.has_lost_floor():
		return states.HANGS
	return states.LEAVES if _stood >= host.stays and not host.is_stood_on else states.NONE
