class_name UnpickWait
extends FSMState

var _left := 0.0
var seen := false

var weaver: UnpickingWeaver:
	get:
		return host as UnpickingWeaver


func _enter() -> void:
	seen = false
	_left = weaver.after


func update(delta: float) -> void:
	var player := weaver.player
	if not seen:
		var past := (player.global_position.x - weaver.global_position.x) * weaver.way
		seen = past > weaver.passed and player.is_on_floor() \
				and absf(player.body_rect().end.y - weaver.global_position.y) < 8.0
		if seen:
			weaver.tick()
		return
	weaver.face(player.global_position.x)
	_left -= delta
	if _left <= 0.0:
		transition_to.emit(states.UNPICK)
