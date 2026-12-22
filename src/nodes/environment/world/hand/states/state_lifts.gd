extends FSMState

const UP := 760.0

var _time := 0.0
var _from := Vector2.ZERO


func _enter() -> void:
	_time = 0.0
	_from = host.figure.wrist
	host.rose.emit()


func update(delta: float) -> void:
	_time += delta
	var share := minf(_time / host.lifts_in, 1.0)
	var figure: BoneHandFigure = host.figure
	# it has to pull before it comes loose
	var up := 10.0 * sin(minf(share * 6.0, 1.0) * PI * 0.5) + UP * pow(maxf(share - 0.12, 0.0) / 0.88, 2.3)
	figure.wrist = _from + Vector2(0.0, -up)
	figure.ground = INF if share > 0.12 else host.place.y
	figure.pitch = lerpf(0.3, 0.08, share)
	for finger in figure.wanted.size():
		figure.wanted[finger] = host.FLAT[finger].lerp(host.FIST[finger], smoothstep(0.05, 0.3, share))
	figure.step(delta)


func _transition() -> int:
	return states.RESTS if _time >= host.lifts_in else states.NONE


func _exit() -> void:
	host.lifted.emit()
