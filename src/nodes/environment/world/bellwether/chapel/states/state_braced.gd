extends ChapelState

const WARNS := 0.5

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	chapel.gait.square_up()


func _exit() -> void:
	chapel.stiffen(false)


func update(delta: float) -> void:
	chapel.gait.stand(delta)
	_time += delta
	if _time - delta <= ChapelGait.SQUARE.y and _time > ChapelGait.SQUARE.y:
		chapel.stiffen(true)
	chapel.warn(_time > ChapelGait.SQUARE.y + chapel.stands_for - WARNS)


func _transition() -> int:
	return states.WALKS if _time >= ChapelGait.SQUARE.y + chapel.stands_for else states.NONE
