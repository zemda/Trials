class_name WormState
extends FSMState

var worm: Worm:
	get:
		return host as Worm
