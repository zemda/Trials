extends ShipState

var _down := false


func _enter() -> void:
	_down = false
	ship.tear(-1.0)


func update(delta: float) -> void:
	var tip := ship.tip(ship.pose)
	var spin := ship.spin + ship.pull * delta
	var next := Transform2D(spin * delta, Vector2.ZERO) * ship.pose
	next.origin.x += (ship.pose * ship.weight_at).x - (next * ship.weight_at).x
	next.origin.y += (ship.pose * tip).y - (next * ship.tip(next)).y
	ship.spin = spin
	if ship.tip(next).x < 0.0:
		ship.hit(ship.tip(next))
		_down = absf(ship.spin) < LooseShip.STILL
	elif ship.is_in_way(next, ship.bow_at):
		ship.spin = 0.0
	else:
		ship.move(next, spin)


func _transition() -> int:
	return states.LYING if _down else states.NONE
