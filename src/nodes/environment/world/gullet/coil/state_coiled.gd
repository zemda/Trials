extends CoilState


func _enter() -> void:
	coil.run_out = 0.0
	coil.offer_rope(false)
	coil.queue_redraw()
