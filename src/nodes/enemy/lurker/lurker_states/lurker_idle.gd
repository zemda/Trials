extends EnemyIdle

const MAX_HANG_TRIES := 15

@export_range(0.0, 1000.0) var ceiling_search_interval: float = 2.0
@export_range(1.0, 1000.0) var max_idle_time: float = 30.0

var _hang_tries: int = 0
var _search_timer: float = 0.0
var _found_ceiling: bool = false


func _enter() -> void:
	super._enter()
	_search_timer = 0.0
	_found_ceiling = false


func update(delta: float) -> void:
	super.update(delta)
	_search_timer += delta
	if _search_timer >= ceiling_search_interval:
		_search_timer = 0.0
		_found_ceiling = host.find_ceiling()


func _transition() -> int:
	if _found_ceiling:
		return states.ATTACHING_CEILING
	if _idle_timer >= max_idle_time:
		return states.WANDER
	var next := super._transition()
	if next != states.NONE:
		return next
	if _hang_tries < MAX_HANG_TRIES and host.find_ceiling():
		_hang_tries += 1
		return states.ATTACHING_CEILING
	return states.NONE
