class_name CoilState
extends FSMState

var coil: HangingCoil:
	get:
		return host as HangingCoil
