extends FSMState

const FROM := Vector2(30.0, -340.0)
const SETTLES := 0.12

var _time := 0.0
var _place := Vector2.ZERO
var _waits := 0.0


func _enter() -> void:
	_time = 0.0
	_waits = host.waits_for_them()
	_place = host.part.player.place_at(0)
	host.figure.hang(_place + FROM)


func update(delta: float) -> void:
	_time += delta
	host.figure.pull(_place + host.figure.hangs_from + FROM * (1.0 - smoothstep(0.0, 1.0, _time / host.comes_in)))


func _transition() -> int:
	return states.PLAYS if _time >= host.comes_in + SETTLES + _waits else states.NONE


func is_ready() -> bool:
	return true
