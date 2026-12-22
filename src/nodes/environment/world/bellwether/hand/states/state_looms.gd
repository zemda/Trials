extends HandState


func update(delta: float) -> void:
	hand.open = ease(share(delta, hand.looms), 0.4)


func _transition() -> int:
	return states.FALLS if clock >= hand.looms else states.NONE
