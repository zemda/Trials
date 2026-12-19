extends TideState

var left := 0.0


func runs() -> bool:
	return true


func _enter() -> void:
	tide.begin_delay()
	left = tide.restart_delay


func update(delta: float) -> void:
	tide.keep_clear_of_feet()
	left -= delta


func _transition() -> int:
	return states.RISING if left <= 0.0 else states.NONE
