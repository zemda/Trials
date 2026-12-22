extends FSMState

## px, from over the edge of the view
const FROM := Vector2(26.0, -330.0)

var _time := 0.0


func _enter() -> void:
	_time = 0.0
	host.figure.hang(host.begins_at() + FROM)
	host.let_down(FROM)


func update(delta: float) -> void:
	_time += delta
	host.let_down(FROM * (1.0 - smoothstep(0.0, 1.0, _time / host.comes_in)))


func _transition() -> int:
	return states.PLAYS if host.tick >= host.begins() else states.NONE
