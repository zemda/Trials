extends ChapelState

const HOLDS := 1.9
const GIVES := 26.0
const PULL := 1900.0
const DEEP := 144.0

var _time := 0.0
var _speed := 0.0


func _enter() -> void:
	_time = 0.0
	_speed = 0.0
	chapel.nave.pass_him(true)
	for hand in chapel.hands:
		hand.hold()
	chapel.kneels.emit()


func update(delta: float) -> void:
	chapel.gait.stand(delta)
	_time += delta
	if _time < HOLDS:
		chapel.drop = GIVES * smoothstep(0.0, HOLDS, _time)
		return
	if chapel.drop >= DEEP:
		return
	if _speed == 0.0:
		chapel.shake_loose()
		chapel.ring.let_go()
	_speed += PULL * delta
	chapel.drop = minf(chapel.drop + _speed * delta, DEEP)
	if chapel.drop >= DEEP:
		chapel.shake_loose()
		chapel.nave.pass_him(false)
		chapel.nave.fall_open()
		chapel.shore.come()
		# from here on it goes with him
		chapel.view.set_deferred("monitoring", false)
