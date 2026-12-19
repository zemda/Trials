class_name HoundCrouch
extends FSMState

var ticks := 0


func _enter() -> void:
	ticks = 0
	var player: Player = host.target()
	if player != null and absf(player.global_position.x - host.global_position.x) > 1.0:
		host.lunge_direction = 1 if player.global_position.x > host.global_position.x else -1
	else:
		host.lunge_direction = host.facing
	host.lock_lunge(player)
	host.velocity.x = 0.0


func update(_delta: float) -> void:
	ticks += 1
	host.velocity.x = 0.0


func total() -> int:
	return maxi(1, roundi(host.lunge_warning * Engine.physics_ticks_per_second))


func progress() -> float:
	return clampf(float(ticks) / total(), 0.0, 1.0)


func _transition() -> int:
	return states.LUNGE if ticks >= total() else states.NONE


func pose(rig: HoundRig, _moved: float, _accel: float) -> void:
	rig.pose_crouch(progress(), true)
