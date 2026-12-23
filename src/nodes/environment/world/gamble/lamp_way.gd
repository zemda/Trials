class_name LampWay
extends GambleWay
## dashes that set out, a lamp at their end and one where he comes down

const DASH := 6.0
## px of the way that are drawn, the first ones lie in the thing that throws
const DRAWN := Vector2(48.0, 150.0)
const UNLIT := 0.3
## the far lamp hangs over his head
const OVER_HEAD := Vector2(0.0, -56.0)

@onready var _near: Sprite2D = $Near
@onready var _far: Sprite2D = $Far


func lead(from: Vector2, to: Vector2, rise: float) -> void:
	super(from, to, rise)
	_near.global_position = at(_part_at(DRAWN.y + DASH))
	_far.global_position = to + OVER_HEAD


func start_at(x: float) -> void:
	var far := _far.global_position
	super(x)
	_far.global_position = far


func _show_lit() -> void:
	self_modulate.a = 1.0 if lit else UNLIT
	_near.get_node("Lit").visible = lit
	_far.get_node("Lit").visible = lit


func _part_at(distance: float) -> float:
	return distance / ((at(0.01) - at(0.0)).length() * 100.0)


func _draw() -> void:
	var step := _part_at(DASH)
	for i in range(int(DRAWN.x / DASH), int(DRAWN.y / DASH), 2):
		draw_line(to_local(at(step * i)), to_local(at(step * (i + 1))), Color.WHITE, 2.0)
