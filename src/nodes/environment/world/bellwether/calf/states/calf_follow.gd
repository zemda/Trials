extends FSMState

const GETS_UP := 80.0


func update(delta: float) -> void:
	var herding := host as CalfHerding
	var calf := herding.calf
	calf.lift = move_toward(calf.lift, 0.0, GETS_UP * delta)
	calf.heel(_spot(herding))


func _spot(herding: CalfHerding) -> float:
	var calf := herding.calf
	if herding.leader != null:
		return herding.leader.at.x - herding.leader.build.half() - calf.build.half() - herding.gap
	var x := GameManager.get_player().global_position.x + herding.ahead
	var off := calf.build.half() + herding.gap
	return clampf(calf.at.x, x - off, x + off)


func _transition() -> int:
	var herding := host as CalfHerding
	return states.SIT if herding.leader == null and herding.still >= herding.sits_after else states.NONE
