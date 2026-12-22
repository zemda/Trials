extends WeaverState


func update(delta: float) -> void:
	weaver.rise(delta)


func _transition() -> int:
	return states.AIMS if weaver.next_stab() <= weaver.warning + weaver.hunts else states.NONE
