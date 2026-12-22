extends PalmState
## shuts behind him, a moment too late


func update(delta: float) -> void:
	hand.close(delta / hand.snaps_in)
	hand.go(hand.height, hand.comes, delta)


func _transition() -> int:
	return states.FIST if hand.shut == 1.0 else states.NONE
