extends FSMState

## s before the blow in which one sees it come
const SEEN := 0.42
const FROM := 250.0
const PULLS_BACK := 26.0

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	var figure: BoneHandFigure = host.figure
	figure.visible = true
	figure.ground = INF
	figure.pitch = 0.12
	figure.wanted = host.OPEN.duplicate()
	figure.wrist = host.lands_at() + Vector2(0.0, -host.WAITS_OVER - FROM)
	figure.settle()
	host.loomed.emit(host.to_global(host.place))


func update(delta: float) -> void:
	_time += delta
	var figure: BoneHandFigure = host.figure
	var left: float = host.warning - host.falls_in - _time
	var comes := smoothstep(0.0, 1.0, 1.0 - clampf((left - 0.14) / (SEEN - 0.14), 0.0, 1.0))
	var back := smoothstep(0.0, 1.0, 1.0 - clampf(left / 0.14, 0.0, 1.0))
	figure.wrist = host.lands_at() + Vector2(0.0, -host.WAITS_OVER - FROM * (1.0 - comes) - PULLS_BACK * back)
	for finger in figure.wanted.size():
		figure.wanted[finger] = host.OPEN[finger] * (0.93 + 0.07 * sin(_time * 7.0 + finger * 0.9)) + Vector3(0.0, 0.0, 18.0 * back)
	figure.step(delta)
	host.shadow.fall_on(host.lands_at(), clampf(_time / host.warning, 0.0, 1.0))


func _transition() -> int:
	return states.FALLS if _time >= host.warning - host.falls_in - 0.0001 else states.NONE
