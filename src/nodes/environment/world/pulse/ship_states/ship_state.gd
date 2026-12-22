class_name ShipState
extends FSMState

var ship: LooseShip:
	get:
		return host as LooseShip
