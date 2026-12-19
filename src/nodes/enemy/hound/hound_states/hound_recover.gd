class_name HoundRecover
extends FSMState

const SKID_DECEL := 900.0

var _winded := 0.0


func _enter() -> void:
	_winded = 0.0


func update(delta: float) -> void:
	if host.is_on_floor():
		host.velocity.x = HoundSkid.slow(host, SKID_DECEL, delta)
	if host.velocity.x == 0.0:
		_winded += delta


func is_skidding() -> bool:
	return host.velocity.x != 0.0


func _transition() -> int:
	return states.HUNT if _winded >= host.recover_time else states.NONE


func pose(rig: HoundRig, _moved: float, _accel: float) -> void:
	if not host.is_on_floor():
		rig.pose_air(false)
	elif absf(host.velocity.x) > 10.0:
		rig.pose_skid()
	else:
		rig.pose_pant()
