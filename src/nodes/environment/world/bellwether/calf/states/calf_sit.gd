extends FSMState

const DEEP := 32.0
const GOES_DOWN := 64.0


func update(delta: float) -> void:
	var calf := (host as CalfHerding).calf
	calf.lift = move_toward(calf.lift, -DEEP, GOES_DOWN * delta)
	calf.heel(calf.at.x)


func _exit() -> void:
	(host as CalfHerding).calf.called.emit()


func _transition() -> int:
	return states.FOLLOW if (host as CalfHerding).still == 0.0 else states.NONE
