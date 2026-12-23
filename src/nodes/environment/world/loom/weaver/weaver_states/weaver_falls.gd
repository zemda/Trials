extends WeaverState

@export var gravity := 980.0
## she curls up smaller than his threads do it
@export var curls := 0.36

var _speed := 0.0


func _enter() -> void:
	_speed = 0.0
	for leg in weaver.legs:
		leg.tuck(curls)


func update(delta: float) -> void:
	_speed += gravity * delta
	weaver.height = maxf(weaver.height - _speed * delta, _floor())
	if weaver.height == _floor():
		weaver.cue.say(&"lies")
		weaver.landed.emit()


func _transition() -> int:
	return states.LIES if weaver.height == _floor() else states.NONE


func _floor() -> float:
	return weaver.size.y * 0.5 * Weaver.TILE
