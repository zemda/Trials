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
	if _stood < host.stays or host.is_stood_on:
		return states.NONE
	if not host.has_him:
		return states.LEAVES
	return states.SINKS if host.carries(GameManager.get_player()) and not host.is_in_air(host.sample()) else states.NONE
