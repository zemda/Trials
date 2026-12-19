class_name TideState
extends TrapState

var tide: Tide:
	get:
		return host as Tide


func runs() -> bool:
	return false
