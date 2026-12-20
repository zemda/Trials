extends VentState


func pose() -> void:
	var progress := clampf(float(ticks) / float(vent.warn_ticks()), 0.0, 1.0)
	vent.art.position.x = sin(float(ticks) * 2.3) * lerpf(0.2, 1.0, progress)
