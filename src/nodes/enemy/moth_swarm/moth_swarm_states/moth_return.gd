extends FSMState


func update(delta: float) -> void:
	host.steer_toward(host.home, host.drift_speed, delta)


func _transition() -> int:
	if host.lit_light_in_range() != null:
		return states.DRAWN
	if host.player_in_sight():
		return states.DRIFT
	return states.NONE
