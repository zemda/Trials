extends FSMState

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.close()


func update(delta: float) -> void:
	_time += delta


func _transition() -> int:
	return states.COMES if host.new_after > 0.0 and _time >= host.new_after else states.NONE
