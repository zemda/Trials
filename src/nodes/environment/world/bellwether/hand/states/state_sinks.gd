extends HandState


func update(delta: float) -> void:
	var gone := share(delta, hand.sinks)
	hand.turn = lerpf(hand.FLAT, PI, smoothstep(0.0, 0.8, gone))
	hand.lift = 1.0 - gone * gone


func _transition() -> int:
	return states.WAITS if clock >= hand.sinks else states.NONE
