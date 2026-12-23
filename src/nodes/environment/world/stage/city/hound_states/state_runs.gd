extends FSMState

const DUCKS := Vector2(1.08, 0.68)

var _crouched := 0.0


func _enter() -> void:
	_crouched = 0.0


func _exit() -> void:
	host.body.scale = Vector2.ONE


func update(delta: float) -> void:
	var at: float = host.back.position.x
	if at == host.leaps_at and host.far() >= host.leaps_at + host.leap.x:
		if _crouched == 0.0:
			host.claws.play()
		_crouched += delta
		host.body.scale = Vector2.ONE.lerp(DUCKS, minf(_crouched / host.crouches * 2.0, 1.0))
		return
	var to := maxf(host.far(), at)
	if at <= host.leaps_at:
		to = minf(to, host.leaps_at)
	host.back.position = Vector2(move_toward(at, to, host.speed * delta), 0.0)


func _transition() -> int:
	return states.LEAPS if _crouched >= host.crouches else states.NONE
