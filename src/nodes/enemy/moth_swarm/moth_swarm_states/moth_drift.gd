extends FSMState


func update(delta: float) -> void:
	var target: Player = host.get_target()
	if target != null:
		host.steer_toward(target.global_position + host.CHEST, host.drift_speed, delta)


func _transition() -> int:
	if host.lit_light_in_range() != null:
		return states.DRAWN
	if not host.player_in_sight():
		return states.RETURN
	return states.NONE
