extends FSMState
## crawls back to where it lurked

var _from := Vector2.ZERO
var _time := 0.0

var weaver: FollowingWeaver:
	get:
		return host as FollowingWeaver


func _enter() -> void:
	_from = weaver.position
	_time = 0.0
	weaver.rotation = 0.0
	weaver.figure.turn_over(false)


func _exit() -> void:
	weaver.modulate.a = 1.0


func update(delta: float) -> void:
	_time += delta
	var share := minf(_time / weaver.home_time, 1.0)
	weaver.face(weaver.get_parent().to_global(weaver.home).x)
	weaver.position = _from.lerp(weaver.home, share)
	weaver.modulate.a = 1.0 if share >= 1.0 else 0.6
	if share >= 1.0:
		transition_to.emit(states.LURK)
