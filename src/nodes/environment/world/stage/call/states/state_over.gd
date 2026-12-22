extends FSMState


func _enter() -> void:
	host.is_over = true
	host.over.emit()
