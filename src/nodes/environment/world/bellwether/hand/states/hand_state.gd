class_name HandState
extends FSMState

var clock := 0.0

var hand: DrownedHand:
	get:
		return host as DrownedHand


func _enter() -> void:
	clock = 0.0


# runs the clock, from 0 to 1
func share(delta: float, time: float) -> float:
	clock = minf(clock + delta, time)
	return clock / time
