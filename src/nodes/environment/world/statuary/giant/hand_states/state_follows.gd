extends PalmState
## empty and open, it comes to the height he stands on


func update(delta: float) -> void:
	hand.open(delta / hand.opens_in)
	hand.go(hand.wanted(), hand.comes, delta)


func _transition() -> int:
	if hand.place_now().grabs:
		return states.GRABS
	return states.HOLDS if hand.holds_him() or hand.prey() != null else states.NONE
