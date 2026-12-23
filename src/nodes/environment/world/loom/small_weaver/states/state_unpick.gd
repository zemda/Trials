extends FSMState

var _rolled := 0.0

var weaver: UnpickingWeaver:
	get:
		return host as UnpickingWeaver


func update(delta: float) -> void:
	var edge := weaver.edge
	var from := weaver.global_position.x
	var to := from + weaver.way * weaver.speed * delta
	var hole := edge.gap_ahead(from, weaver.way, weaver.wide)
	var at_hole := (to - hole.x) * weaver.way > -ClothEdge.CELL
	if at_hole:
		to = hole.x
	edge.unpick(from, to)
	weaver.figure.face(weaver.way)
	weaver.position.x += to - from
	_rolled += absf(to - from)
	if _rolled >= LoomCloth.TILE:
		_rolled -= LoomCloth.TILE
		weaver.tick()
	if at_hole:
		transition_to.emit(states.ROUND)
	elif (to - edge.ends_at(weaver.way)) * weaver.way >= 0.0:
		transition_to.emit(states.GONE)
