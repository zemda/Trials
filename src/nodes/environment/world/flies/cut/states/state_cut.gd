extends FSMState


func _enter() -> void:
	host.carries(false)
	host.fell.emit()


func update(delta: float) -> void:
	host.time += delta
