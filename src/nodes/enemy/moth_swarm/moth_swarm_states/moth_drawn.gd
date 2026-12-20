extends FSMState


func _enter() -> void:
	host.light = host.lit_light_in_range()


func update(delta: float) -> void:
	if is_instance_valid(host.light):
		host.steer_toward(host.light.light_position(), host.draw_speed, delta)


func _transition() -> int:
	if not is_instance_valid(host.light) or not host.light.is_lit():
		return states.DRIFT
	if host.global_position.distance_to(host.light.light_position()) <= host.orbit_radius:
		return states.ORBIT
	return states.NONE
