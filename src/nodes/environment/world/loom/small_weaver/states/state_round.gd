extends FSMState
## sits and looks at him, then crawls round under the hole

## px it goes under the edge
const UNDER := 30.0
const BEHIND := 0.45

var _time := 0.0
var _near := Vector2.ZERO
var _far := 0.0

var weaver: UnpickingWeaver:
	get:
		return host as UnpickingWeaver


func _enter() -> void:
	_time = 0.0
	_near = weaver.position
	var hole := weaver.edge.gap_ahead(weaver.global_position.x - weaver.way, weaver.way, weaver.wide)
	_far = _near.x + (hole.y - weaver.global_position.x)
	weaver.duck(weaver.sits)


func _exit() -> void:
	weaver.modulate.a = 1.0


func update(delta: float) -> void:
	_time += delta
	if _time < weaver.sits:
		weaver.face(weaver.player.global_position.x)
		return
	var share := minf((_time - weaver.sits) / (weaver.round_time - weaver.sits), 1.0)
	weaver.figure.face(weaver.way)
	weaver.position = Vector2(lerpf(_near.x, _far, share), _near.y + sin(share * PI) * UNDER)
	weaver.modulate.a = 1.0 if share >= 1.0 else BEHIND
	if share >= 1.0:
		weaver.position.y = _near.y
		transition_to.emit(states.UNPICK)
