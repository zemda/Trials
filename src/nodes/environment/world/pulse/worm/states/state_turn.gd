extends WormState
## stands still, shivers and grows a head at its old tail

const TAKES := 0.5
const SHAKE := Vector2(0.0, 1.5)

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	worm.carry(0.0)


func update(delta: float) -> void:
	_time += delta
	worm.grown = minf(_time / TAKES, 1.0)
	worm.place(SHAKE * sin(_time * 90.0) * (1.0 - worm.grown))


func _transition() -> int:
	return states.CRAWL if _time >= TAKES else states.NONE
