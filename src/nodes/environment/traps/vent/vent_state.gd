class_name VentState
extends TrapState

var vent: Vent:
	get:
		return host as Vent


func _transition() -> int:
	var stage := vent.stage()
	return states.NONE if stage == state_index else stage
