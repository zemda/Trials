extends ShipState


func _transition() -> int:
	return states.HANGING if ship.is_turned_in_her_hall() else states.NONE
