extends CrusherState

var _landed: bool = false


func is_lethal() -> bool:
	return true


func _enter() -> void:
	_landed = false
	crusher.begin_slam()


func update(_delta: float) -> void:
	crusher.slam_ticks += 1
	_landed = crusher.slam_step()


func _transition() -> int:
	if _landed:
		return states.REST
	return states.NONE
