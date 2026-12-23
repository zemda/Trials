extends PalmState
## somebody is on it, the fingers rise over him

## this far shut it shuts all the way once he is off, so nobody hops back on for another ride
const TOO_LATE := 0.15


func update(delta: float) -> void:
	if hand.propped:
		hand.halt()
		return
	var prey := hand.prey()
	if prey != null:
		hand.seize(prey)
	hand.close(delta / (hand.shuts_in if prey == null or hand.holds_him() else hand.eats_in))
	if hand.holds_him():
		hand.go(hand.place_now().rise, hand.lifts, delta)
	else:
		hand.go(hand.wanted(), hand.comes, delta)


func _transition() -> int:
	if hand.shut == 1.0:
		return states.FIST
	if hand.place_now().grabs and hand.prey() == null:
		return states.GRABS
	if hand.holds_him() or hand.prey() != null:
		return states.NONE
	return states.SNAPS if hand.shut > TOO_LATE and hand.place_now().shuts else states.FOLLOWS
