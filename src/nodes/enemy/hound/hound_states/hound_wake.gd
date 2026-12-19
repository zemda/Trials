class_name HoundWake
extends FSMState

const WAKE_TIME := 0.45

var _ticks := 0


func _enter() -> void:
	_ticks = 0
	host.alert_pack()


func update(_delta: float) -> void:
	_ticks += 1
	if host.is_on_floor():
		host.velocity.x = 0.0


func progress() -> float:
	return clampf(_ticks / (WAKE_TIME * Engine.physics_ticks_per_second), 0.0, 1.0)


func _transition() -> int:
	return states.HUNT if progress() >= 1.0 else states.NONE


func pose(rig: HoundRig, _moved: float, _accel: float) -> void:
	rig.pose_wake(progress())
