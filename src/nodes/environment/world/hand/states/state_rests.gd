extends FSMState


func _enter() -> void:
	host.figure.visible = false
	host.shadow.visible = false
	host.has_hold = false
