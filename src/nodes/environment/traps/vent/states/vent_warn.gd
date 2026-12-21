extends VentState


func heat() -> float:
	return clampf(float(ticks) / float(vent.warn_ticks()), 0.0, 1.0)


func pose() -> void:
	vent.art.position.x = sin(float(ticks) * 2.3) * lerpf(0.2, 1.0, heat())
