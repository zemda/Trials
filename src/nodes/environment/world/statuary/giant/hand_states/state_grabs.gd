extends PalmState
## empty and open it comes for him where he stands on something else, and shuts as soon as it is there


func _enter() -> void:
	hand.pass_by(true)


func _exit() -> void:
	hand.pass_by(false)


func update(delta: float) -> void:
	hand.go(hand.wanted(), hand.comes, delta)
	if hand.is_there():
		hand.close(delta / hand.grabs_in)
	else:
		hand.open(delta / hand.opens_in)


func _transition() -> int:
	if hand.shut == 1.0:
		return states.FIST
	return states.NONE if hand.place_now().grabs else states.FOLLOWS
