extends VentState


func heat() -> float:
	return 1.0 - clampf(float(ticks) / float(Vent.COOL_TICKS), 0.0, 1.0)
