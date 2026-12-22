class_name EmptyGlove
extends Node2D
## A glove of the two up there, resting on its fingertips. When its string is gone it falls in on itself, nobody is in it.

const CLOTH := Color(0.62, 0.6, 0.56)
const EDGE := Color(0.9, 0.88, 0.82)
const INSIDE := Color(0.03, 0.03, 0.04)
## px over its place, fingertips on it, the cuff open to the top
const SHAPE: PackedVector2Array = [
	Vector2(-34.0, -92.0), Vector2(-38.0, -52.0), Vector2(-54.0, -36.0), Vector2(-58.0, -3.0), Vector2(-48.0, 0.0),
	Vector2(-38.0, -24.0), Vector2(-32.0, -2.0), Vector2(-22.0, 0.0), Vector2(-17.0, -26.0), Vector2(-10.0, -1.0),
	Vector2(1.0, 0.0), Vector2(5.0, -26.0), Vector2(13.0, -1.0), Vector2(23.0, -2.0), Vector2(24.0, -30.0),
	Vector2(35.0, -3.0), Vector2(44.0, -6.0), Vector2(40.0, -52.0), Vector2(34.0, -92.0),
]
const FALLS := 620.0
## s from the fingers to the cuff
const SPREADS := 0.35

@export var is_right := false

var _time := -1.0
var _points := SHAPE.duplicate()


func _ready() -> void:
	scale.x = -1.0 if is_right else 1.0
	set_process(false)


func fold() -> void:
	_time = 0.0
	set_process(true)


func fill() -> void:
	_time = -1.0
	_points = SHAPE.duplicate()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for i in SHAPE.size():
		var from := SHAPE[i]
		var since := maxf(_time - SPREADS * absf(from.x) / 60.0, 0.0)
		var lies := -3.0 - 5.0 * fposmod(i * 0.62, 1.0) + from.y * 0.06
		var y := minf(from.y + FALLS * 0.5 * since * since, maxf(lies, from.y))
		var down := (y - from.y) / maxf(lies - from.y, 1.0)
		_points[i] = Vector2(from.x * lerpf(1.0, 1.22, clampf(down, 0.0, 1.0)), y)
	queue_redraw()
	if _time > 1.4:
		set_process(false)


func _draw() -> void:
	draw_colored_polygon(_points, CLOTH) if _is_simple() else draw_polyline(_points, CLOTH, 9.0)
	draw_polyline(_points, EDGE, 1.5)
	var cuff := (_points[0] + _points[-1]) * 0.5
	draw_set_transform(cuff, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, _points[0].distance_to(_points[-1]) * 0.5, INSIDE)
	draw_arc(Vector2.ZERO, _points[0].distance_to(_points[-1]) * 0.5, 0.0, TAU, 20, EDGE, 2.0)
	draw_set_transform(Vector2.ZERO)


func _is_simple() -> bool:
	return not Geometry2D.triangulate_polygon(_points).is_empty()
