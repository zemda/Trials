extends FSMState
## stands dead still, looks at him, then makes off

var _left := 0.0

var weaver: SmallWeaver:
	get:
		return host as SmallWeaver


func _enter() -> void:
	_left = weaver.hush


func update(delta: float) -> void:
	if _left > 0.0 and _left <= delta:
		weaver.cue.say(&"scurry")
	_left -= delta
	if _left > 0.0:
		weaver.face(weaver.player.global_position.x)
	elif weaver.walk(weaver.home + weaver.way_out, weaver.scurry, delta):
		transition_to.emit(states.GONE)
