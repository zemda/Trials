extends FSMState
## the hand has it, it hangs in its fist without a will

## between palm and finger ends
const HELD := 4
const IN_FIST := Vector2(0.0, 24.0)
## s until it has slipped down there behind the bones
const SLIPS := 0.52

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.figure.cross
	host.figure.lose_will()


func update(delta: float) -> void:
	_time += delta
	host.figure.pull(_from.lerp(host.taker.grip() + IN_FIST + host.figure.hangs_from, minf(_time / 0.12, 1.0)))
	host.figure.z_index = HELD if _time > SLIPS else 0


func _transition() -> int:
	return states.AWAY if host.taker.is_resting() else states.NONE


func _exit() -> void:
	host.figure.z_index = 0
