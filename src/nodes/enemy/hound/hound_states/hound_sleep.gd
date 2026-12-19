class_name HoundSleep
extends FSMState


func _enter() -> void:
	host.velocity.x = 0.0


func update(_delta: float) -> void:
	if host.is_on_floor():
		host.velocity.x = 0.0


func _transition() -> int:
	return states.WAKE if host.wants_to_wake() else states.NONE


func pose(rig: HoundRig, _moved: float, _accel: float) -> void:
	rig.pose_sleep()
