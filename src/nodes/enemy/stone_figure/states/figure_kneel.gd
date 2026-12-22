extends FSMState


func _transition() -> int:
	var figure := host as StoneFigure
	return states.FOLLOW if figure.stirs and figure.woken() else states.NONE
