class_name GambleWay
extends Node2D
## one of the two ways a throw can go: dashes that set out, a lamp at their end and one where he comes down

const DASH := 6.0
## px of the way that are drawn, the first ones lie in the thing that throws
const DRAWN := Vector2(48.0, 150.0)
const UNLIT := 0.3
## the far lamp hangs over his head
const OVER_HEAD := Vector2(0.0, -56.0)

var lit := false:
	set(value):
		lit = value
		self_modulate.a = 1.0 if lit else UNLIT
		_near.get_node("Lit").visible = lit
		_far.get_node("Lit").visible = lit

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _rise := 0.0

@onready var _near: Sprite2D = $Near
@onready var _far: Sprite2D = $Far


func lead(from: Vector2, to: Vector2, rise: float) -> void:
	_from = from
	_to = to
	_rise = rise
	_near.global_position = at(_part_at(DRAWN.y + DASH))
	_far.global_position = to + OVER_HEAD
	lit = false


func set_out_from(from: Vector2) -> void:
	_from = from


## where he is after this part of the flight, 0 to 1
func at(part: float) -> Vector2:
	return _from.lerp(_to, part) + Vector2.UP * _rise * 4.0 * part * (1.0 - part)


## the way he sets out, as a turn away from straight up
func heading() -> float:
	return (at(0.01) - at(0.0)).angle_to(Vector2.UP) * -1.0


func side() -> float:
	return signf(_to.x - _from.x)


func _part_at(distance: float) -> float:
	return distance / ((at(0.01) - at(0.0)).length() * 100.0)


func _draw() -> void:
	var step := _part_at(DASH)
	for i in range(int(DRAWN.x / DASH), int(DRAWN.y / DASH), 2):
		draw_line(to_local(at(step * i)), to_local(at(step * (i + 1))), Color.WHITE, 2.0)
