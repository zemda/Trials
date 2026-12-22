extends WormState
## too short to live, falls apart under him

const TAKES := 0.5
const SHAKE := Vector2(2.0, 1.0)

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	worm.carry(0.0)


func _exit() -> void:
	worm.modulate.a = 1.0


func update(delta: float) -> void:
	_time += delta
	worm.grown = minf(worm.grown, 1.0 - _time / TAKES)
	worm.modulate.a = 1.0 - 0.7 * _time / TAKES
	worm.place(SHAKE * sin(_time * 90.0))
	if _time >= TAKES:
		worm.leave()
