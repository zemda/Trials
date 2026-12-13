extends FSMState

const SKID_DECEL := 900.0

var _winded := 0.0


func _enter() -> void:
	_winded = 0.0


func update(delta: float) -> void:
	if host.is_on_floor():
		var speed := move_toward(host.velocity.x, 0.0, SKID_DECEL * delta)
		if speed != 0.0 and host.hunt.edge_ahead(host, signf(speed), absf(speed) * delta):
			speed = 0.0
		host.velocity.x = speed
	if host.velocity.x == 0.0:
		_winded += delta


func is_skidding() -> bool:
	return host.velocity.x != 0.0


func _transition() -> int:
	return states.HUNT if _winded >= host.recover_time else states.NONE
