extends ShipState


func _transition() -> int:
	return states.SLIDING if ship.corks_at != 0.0 and ship.is_left_behind() else states.NONE
