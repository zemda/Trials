extends FSMState
## the loose end creeps across

const BEAT := 0.2

var _gone := 0.0
var _beat := 0.0

var weaver: YarnWeaver:
	get:
		return host as YarnWeaver


func _enter() -> void:
	_gone = 0.0
	_beat = 0.0
	weaver.face(weaver.global_position.x + 1.0)


func update(delta: float) -> void:
	_gone += delta
	_beat -= delta
	if _beat <= 0.0:
		_beat = BEAT
		weaver.tick()
	var start := weaver.global_position + weaver.from
	var share := minf(_gone / weaver.pull_time, 1.0)
	weaver.yarn.trail(start, start.lerp(weaver.global_position + weaver.to, share), false, delta)
	if share >= 1.0:
		transition_to.emit(states.HOLD)
