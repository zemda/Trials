class_name QuillerFire
extends FSMState

var _ticks := 0
var _reload := 1


func _enter() -> void:
	_ticks = 0
	_reload = host.ticks_of(host.reload_time)
	host.fire_bolt()


func update(_delta: float) -> void:
	_ticks += 1


func progress() -> float:
	return clampf(float(_ticks) / _reload, 0.0, 1.0)


func _transition() -> int:
	return states.WATCH if _ticks >= _reload else states.NONE
