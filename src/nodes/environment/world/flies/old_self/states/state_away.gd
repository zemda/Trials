extends FSMState

var _left := 0.0


func _enter() -> void:
	_left = host.pauses if host.taker != null else 0.0
	host.taker = null
	host.figure.visible = false


func update(delta: float) -> void:
	_left -= delta


func _transition() -> int:
	return states.COMES if is_ready() and host.may_come() else states.NONE


func is_ready() -> bool:
	return _left <= 0.0 and host.is_needed()
