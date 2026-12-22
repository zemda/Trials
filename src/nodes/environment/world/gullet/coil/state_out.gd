extends CoilState


func _enter() -> void:
	coil.offer_rope(true)
	coil.set_physics_process(false)
	coil.queue_redraw()
