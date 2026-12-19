extends TideState


func _transition() -> int:
	if not tide.start_on_ready and tide.feet() >= tide.start_height:
		return states.WAITING
	return states.DELAY
