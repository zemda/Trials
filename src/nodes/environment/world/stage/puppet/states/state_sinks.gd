extends FSMState
## Its part is over and he stands on it, so it goes down with him and lies there until he is off.

const DEPTH := 13.0
const FOLDS := 0.5
## seconds he slides from its back to the floor
const SLIDES := 0.35

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.global_position


func update(delta: float) -> void:
	_time += delta
	var down := DEPTH * smoothstep(0.0, FOLDS, _time)
	host.figure.fold(down)
	if host.bears > 0.0:
		down = lerpf(down, host.FEET - host.TOP, smoothstep(0.0, SLIDES, _time - FOLDS - host.bears))
	host.global_position = _from + Vector2(0.0, down)


func _transition() -> int:
	if not host.has_him or host.bears > 0.0 and _time >= FOLDS + host.bears + SLIDES:
		return states.LEAVES
	return states.NONE
