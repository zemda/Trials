extends FSMState


func _enter() -> void:
	host.time = 0.0
	host.carries(true)
	if host.own != null:
		host.own.give(true)
	for glove: EmptyGlove in host.gloves:
		glove.fill()
	host.queue_redraw()
