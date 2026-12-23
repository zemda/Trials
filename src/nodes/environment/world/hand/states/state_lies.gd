extends FSMState

const SINKS := 30.0
## s the blow goes on once it is down
const STRIKES := 0.05

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.hit()


func update(delta: float) -> void:
	_time += delta
	var figure: BoneHandFigure = host.figure
	figure.wrist = host.lands_at() + Vector2(0.0, SINKS * exp(-_time * 8.0) * sin(_time * 24.0))
	# it takes hold of what it finds
	var grabs := smoothstep(0.16, 0.42, _time)
	for finger in figure.wanted.size():
		var flat: Vector3 = host.FLAT[finger]
		figure.wanted[finger] = Vector3(flat.x * (1.0 - 0.42 * grabs), flat.y, flat.z - 12.0 * grabs)
	figure.step(delta)
	if _time < STRIKES:
		host.crush()


func _transition() -> int:
	if host.has_crushed:
		return states.NONE
	return states.LIFTS if _time >= (host.holds_for if host.has_hold else host.lies_for) else states.NONE
