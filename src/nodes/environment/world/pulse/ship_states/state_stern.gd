extends ShipState


func _enter() -> void:
	ship.tear(0.0)


func update(delta: float) -> void:
	var spin := ship.spin - ship.pull * cos(ship.pose.get_rotation()) * delta
	var hold := ship.pose * ship.bow_hold
	var next := Transform2D(spin * delta, Vector2.ZERO) * ship.pose
	next.origin += hold - next * ship.bow_hold
	ship.spin = spin
	if ship.is_in_way(next, ship.stern_lands):
		ship.spin = 0.0
		return
	var tip := ship.tip(next)
	if (next * tip).y <= -ship.height:
		ship.hit(tip)
	else:
		ship.move(next, spin)


func _transition() -> int:
	var rests := absf(ship.spin) < LooseShip.STILL and ship.touches()
	return states.BOW if rests and ship.is_turned_in_her_hall() and ship.player_at() < ship.bow_at else states.NONE
