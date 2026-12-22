extends FSMState

var _snapped := 0


func _enter() -> void:
	_snapped = 0
	if host.own != null:
		host.own.let_go()


func update(delta: float) -> void:
	host.time += delta
	if _snapped > host.strings or host.time < host.snaps_at(_snapped):
		return
	host.play_tone(_snapped)
	if _snapped == host.strings and host.own != null:
		host.own.give(false)
	elif _snapped < host.gloves.size():
		host.gloves[_snapped].fold()
	_snapped += 1


func _transition() -> int:
	return states.CUT if host.time >= host.ends_at() else states.NONE
