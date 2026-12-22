extends FSMState

## seconds a press of X waits for him to stand on the mark
const WAITS := 0.7
## seconds X is held to clear the scene
const CLEARS := 0.8

var _asked := 0.0
var _held := 0.0


func _enter() -> void:
	_asked = 0.0
	_held = 0.0
	host.begin_take()


func update(delta: float) -> void:
	_asked = WAITS if Input.is_action_just_pressed(AgainInput.ACTION) else maxf(_asked - delta, 0.0)
	_held = _held + delta if Input.is_action_pressed(AgainInput.ACTION) else 0.0
	host.record()


func _transition() -> int:
	var clears := _asked > 0.0 if host.clears_on_tap else _held >= CLEARS
	if clears and host.cast.knows_anyone():
		host.is_cleared = true
		return states.CURTAIN
	if host.has_a_wish() and host.mark.is_content(host.player):
		return states.KNOCKS
	var below: ChalkMark = host.mark_below_him() if _asked > 0.0 else null
	if below != null:
		host.mark = below
		return states.KNOCKS
	host.mark.is_asked_for = _asked > 0.0
	return states.NONE


func _exit() -> void:
	host.mark.is_asked_for = false
