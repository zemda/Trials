extends FSMState

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.figure.wrist
	host.figure.ground = host.place.y
	host.figure.wanted = host.FLAT.duplicate()
	host.fell.emit()


func update(delta: float) -> void:
	_time += delta
	var share := minf(_time / host.falls_in, 1.0)
	var figure: BoneHandFigure = host.figure
	figure.wrist = _from.lerp(host.lands_at(), pow(share, 1.7))
	figure.pitch = lerpf(0.12, 0.3, share)
	figure.step(delta)
	host.shadow.fall_on(host.lands_at(), 1.0 - (host.falls_in - _time) / host.warning)
	host.crush()


func _transition() -> int:
	return states.LIES if _time >= host.falls_in - 0.0001 else states.NONE


func _exit() -> void:
	host.shadow.visible = false
