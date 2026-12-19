class_name HoundSkid
extends RefCounted


static func slow(hound: Hound, decel: float, delta: float) -> float:
	var speed := move_toward(hound.velocity.x, 0.0, decel * delta)
	if speed != 0.0 and edge_ahead(hound, signf(speed), absf(speed) * delta):
		speed = 0.0
	return speed


static func edge_ahead(hound: Hound, direction: float, step: float) -> bool:
	var finder := hound.path_finder()
	var profile := hound.get_movement_profile()
	var graph := finder.graph_for(profile)
	if graph == null:
		return true
	var probe := hound.global_position + Vector2(direction * (step + 1.0), 0.0)
	return not graph.is_standable(finder.standing_cell(profile, probe))
