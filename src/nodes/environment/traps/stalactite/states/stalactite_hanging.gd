extends StalactiteState


func is_lethal() -> bool:
	return rock.deadly_when_hanging


func _transition() -> int:
	if rock.sees_player():
		return states.WARNING
	return states.NONE
