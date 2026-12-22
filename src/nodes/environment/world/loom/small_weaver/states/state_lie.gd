extends FSMState
## on its back, offended if the plate has it

const PATIENCE := 1.0

var _left := 0.0

var weaver: FollowingWeaver:
	get:
		return host as FollowingWeaver


func _enter() -> void:
	_left = PATIENCE
	weaver.rotation = 0.0
	weaver.figure.turn_over(true)
	weaver.tick()


func update(delta: float) -> void:
	if weaver.settled:
		return
	if weaver.over_plate():
		weaver.settled = true
		return
	_left -= delta
	if _left <= 0.0:
		transition_to.emit(states.HOME)
