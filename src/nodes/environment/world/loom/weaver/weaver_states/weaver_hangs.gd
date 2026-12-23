extends WeaverState


func update(delta: float) -> void:
	weaver.rise(delta)


func _transition() -> int:
	var soon := weaver.beat.runs and weaver.next_stab() <= weaver.warning + weaver.hunts
	return states.AIMS if soon else states.NONE
