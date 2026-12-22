extends FSMState


func _enter() -> void:
	host.crowd.visible = false
	host.crowd.process_mode = Node.PROCESS_MODE_DISABLED
	host.mark.visible = true


func _transition() -> int:
	return states.KNOCKS if host.mark.is_content(GameManager.get_player()) else states.NONE


func _exit() -> void:
	host.mark.forget()
	host.mark.visible = false
