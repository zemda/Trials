extends FSMState

# ticks off the floor before a pull from the ground turns into a hang
const FLOOR_GRACE := 6

var _off_floor_ticks := 0


func _enter() -> void:
	_off_floor_ticks = 0


func update(delta: float) -> void:
	if not host.hooked:
		return
	_off_floor_ticks = 0 if host.get_parent().is_on_floor() else _off_floor_ticks + 1
	if _off_floor_ticks > FLOOR_GRACE:
		host.stop_pulling()
		host.swing(delta)
	else:
		host.stand_and_pull(delta)


func _transition() -> int:
	if not Input.is_action_pressed("grapple") or not host.hooked:
		return states.IDLE
	if not host.is_pulling():
		return states.SWING
	return states.NONE
