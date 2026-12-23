extends HandState

signal loosened

const EDGE_TIME := 0.15
const FLICKER := 0.09


func _enter() -> void:
	super()
	hand.land()


func update(delta: float) -> void:
	clock += delta
	if clock > hand.lies - hand.warns and clock - delta <= hand.lies - hand.warns:
		loosened.emit()
	var dim := clock > hand.lies - hand.warns and fmod(clock, FLICKER * 2.0) < FLICKER
	hand.shine(0.15 if dim else minf(clock / EDGE_TIME, 1.0))


func _exit() -> void:
	hand.let_go()


func _transition() -> int:
	return states.SINKS if clock >= hand.lies else states.NONE
