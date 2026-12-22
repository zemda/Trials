class_name SoftNet
extends StageFloor
## dips under whoever is in it

const ROPE := Color(0.7, 0.72, 0.75)

## px at its deepest
@export var sag := 7.0
## px a second it gives way and comes back
@export var gives := 60.0

var _depth := 0.0
var _at := 0.0


func _physics_process(delta: float) -> void:
	var here := standing()
	var depth := move_toward(_depth, sag if not here.is_empty() else 0.0, gives * delta)
	var at := _at
	if not here.is_empty():
		at = clampf(here[0], TILE, length * TILE - TILE)
	if depth == _depth and (is_zero_approx(depth) or at == _at):
		return
	_depth = depth
	_at = at
	queue_redraw()


func _draw() -> void:
	var wide := length * TILE
	var low := Vector2(_at if _depth > 0.0 else wide / 2.0, _depth)
	for under in [0.0, THICK, 2.0 * THICK]:
		var drop := Vector2(0.0, under)
		draw_polyline([drop, low + drop * 0.7, Vector2(wide, under)], ROPE, 1.0)
	for i in length + 1:
		var x := i * TILE
		var y := _depth * (x / low.x if x < low.x else (wide - x) / (wide - low.x))
		draw_line(Vector2(x, y), Vector2(x, y + 2.0 * THICK), ROPE, 1.0)
