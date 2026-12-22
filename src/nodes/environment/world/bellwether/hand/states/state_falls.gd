extends HandState


func update(delta: float) -> void:
	var was := maxf(hand.turn, 0.0)
	var gone := share(delta, hand.falls)
	hand.turn = lerpf(-hand.LEAN, hand.FLAT, gone * gone)
	hand.reach = lerpf(hand.RAISED, 1.0, gone)
	hand.open = 1.0 - gone * gone
	if hand.turn > 0.0:
		hand.sweep(was)


func _transition() -> int:
	return states.LIES if clock >= hand.falls else states.NONE
