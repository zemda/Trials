extends FSMState

var _angle := 0.0


func _enter() -> void:
	_angle = (host.global_position - host.light.light_position()).angle()


func update(delta: float) -> void:
	if is_instance_valid(host.light):
		_angle += host.orbit_speed * delta
		host.global_position = host.light.light_position() + Vector2.from_angle(_angle) * host.orbit_radius


func _transition() -> int:
	if not is_instance_valid(host.light) or not host.light.is_lit():
		return states.DRIFT
	return states.NONE
