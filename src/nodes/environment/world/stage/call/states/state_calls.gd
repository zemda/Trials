extends FSMState

const GOES_IN := 0.4


func _enter() -> void:
	host.crowd.fill(host.tries)
	host.crowd.visible = true
	host.crowd.modulate.a = 1.0
	host.crowd.process_mode = Node.PROCESS_MODE_INHERIT
	host.began.emit()


func update(_delta: float) -> void:
	host.crowd.modulate.a = clampf((host.crowd.lasts() + GOES_IN - host.crowd.time) / GOES_IN, 0.0, 1.0)


func _transition() -> int:
	var is_skipped := Input.is_action_just_pressed(AgainInput.ACTION)
	return states.OVER if is_skipped or host.crowd.time > host.crowd.lasts() + GOES_IN else states.NONE


func _exit() -> void:
	host.crowd.visible = false
	host.crowd.process_mode = Node.PROCESS_MODE_DISABLED
	host.crowd.clear()
