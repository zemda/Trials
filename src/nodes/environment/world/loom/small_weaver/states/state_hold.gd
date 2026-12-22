extends FSMState

var _left := 0.0

var weaver: YarnWeaver:
	get:
		return host as YarnWeaver


func _enter() -> void:
	_left = weaver.held
	weaver.yarn.tie(weaver.global_position + weaver.from, weaver.global_position + weaver.to)


func update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		transition_to.emit(states.REST)
