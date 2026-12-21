class_name VentState
extends TrapState

var vent: Vent:
	get:
		return host as Vent


## how hot the grate glows, 0 cold to 1 erupting
func heat() -> float:
	return 0.0


func _transition() -> int:
	var stage := vent.stage()
	return states.NONE if stage == state_index else stage
