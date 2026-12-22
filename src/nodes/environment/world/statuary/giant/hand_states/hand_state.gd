class_name PalmState
extends FSMState

var hand: GiantHand:
	get:
		return host as GiantHand
