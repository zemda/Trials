class_name YarnRest
extends FSMState

var wait := 0.0

var weaver: YarnWeaver:
	get:
		return host as YarnWeaver


func _enter() -> void:
	wait = weaver.rest
	weaver.yarn.roll_up()


func update(delta: float) -> void:
	wait -= delta
	if wait <= 0.0:
		transition_to.emit(states.PULL)
