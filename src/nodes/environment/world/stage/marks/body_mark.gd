class_name BodyMark
extends ChalkMark
## Wants to see him fail: he falls on it or is struck there.

## px he has to fall
@export var fall := 96.0

var _top := INF
var _is_struck := false


func is_content(player: Player) -> bool:
	if not player.is_on_floor():
		_top = minf(_top, player.global_position.y)
		return _is_struck
	var fell := global_position.y - _top >= fall and holds(player)
	_top = INF
	return fell or _is_struck


## called instead of killing him by what strikes him on it
func strike() -> void:
	_is_struck = true


func is_struck() -> bool:
	return _is_struck


func forget() -> void:
	_top = INF
	_is_struck = false
