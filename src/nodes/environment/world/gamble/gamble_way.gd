class_name GambleWay
extends Node2D
## one of the two ways a throw can go

var lit := false:
	set(value):
		lit = value
		_show_lit()

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _rise := 0.0


func lead(from: Vector2, to: Vector2, rise: float) -> void:
	_from = from
	_to = to
	_rise = rise
	lit = false


func set_out_from(from: Vector2) -> void:
	_from = from


## its near end goes along with what throws
func start_at(x: float) -> void:
	global_position.x = x


## where he is after this part of the flight, 0 to 1
func at(part: float) -> Vector2:
	return _from.lerp(_to, part) + Vector2.UP * _rise * 4.0 * part * (1.0 - part)


## the way he sets out, as a turn away from straight up
func heading() -> float:
	return (at(0.01) - at(0.0)).angle_to(Vector2.UP) * -1.0


func side() -> float:
	return signf(_to.x - _from.x)


func _show_lit() -> void:
	pass
