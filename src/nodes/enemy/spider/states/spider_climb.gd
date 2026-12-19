class_name SpiderClimb
extends SpiderThreadState


func update(delta: float) -> void:
	var descent := spider.descent
	var step := descent.climb_speed * delta
	descent.travel = maxf(descent.travel - step, 0.0)
	descent.climbed += step
	_climb(spider.state_time, 0.0, delta)


func _transition() -> int:
	return _rest() if _topped else states.NONE
