extends FSMState
## opens slowly while it takes a step along the hem, then shuts at once

const SNAP := 0.12

var _time := 0.0
var _steps := 0

var weaver: TrimmingWeaver:
	get:
		return host as TrimmingWeaver


func _enter() -> void:
	_time = 0.0
	_steps = 0


func update(delta: float) -> void:
	if weaver.rests:
		weaver.face(weaver.global_position.x + weaver.along)
		return
	_time += delta
	var opens := weaver.every - SNAP
	weaver.pose_scissors(1.0 - smoothstep(0.0, opens * 0.7, _time) if _time < opens else (_time - opens) / SNAP)
	weaver.walk(weaver.home + Vector2(_place(), 0.0), weaver.pace, delta)
	if _time >= weaver.every:
		_time -= weaver.every
		_steps += 1
		weaver.tick()
		weaver.cue.say(&"cut", 0.3)


## there and back
func _place() -> float:
	return signf(weaver.along) * pingpong(_steps * weaver.step, absf(weaver.along))
