extends FSMState
## a new one is let down before the old, it waits over whoever stands there

const WAITS_AT := 0.72


func _enter() -> void:
	host.down = 0.0
	host.gap = Vector2.ZERO
	host.close(false)


func update(delta: float) -> void:
	var is_in_the_way: bool = host.down >= WAITS_AT and not host.is_free()
	host.down = minf(host.down + (0.0 if is_in_the_way else delta / host.comes_in), 1.0)
	host.queue_redraw()


func _transition() -> int:
	return states.WHOLE if host.down >= 1.0 else states.NONE
