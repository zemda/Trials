extends EnemyIdle


func _transition() -> int:
	var next := super._transition()
	if next == states.NONE and _idle_timer >= _idle_duration and host.should_wander:
		return states.WANDER
	return next
