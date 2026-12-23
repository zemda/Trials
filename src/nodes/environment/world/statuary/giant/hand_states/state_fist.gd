extends PalmState
## shut. With something in it it carries whoever stands on it, an empty one only waits until he is gone and opens

## s an empty one stays shut
const EMPTY := 0.8

var _left := 0.0


func _enter() -> void:
	_left = EMPTY
	hand.clench(true)


func _exit() -> void:
	hand.clench(false)


func update(delta: float) -> void:
	_left -= delta
	if hand.prey() == null:
		hand.go(hand.height, hand.comes, delta)
	elif hand.holds_him():
		hand.go(hand.place_now().rise_fed, hand.feeds, delta)
	else:
		hand.go(hand.wanted(), hand.comes, delta)


func _transition() -> int:
	if hand.prey() != null and hand.place_now().grabs:
		hand.throw_away()
		return states.FOLLOWS
	return states.FOLLOWS if _left <= 0.0 and hand.prey() == null and not hand.is_on_fist() else states.NONE
