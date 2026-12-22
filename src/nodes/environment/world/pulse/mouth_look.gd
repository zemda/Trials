class_name MouthLook
extends Node2D

const LIPS := Color(0.55, 0.45, 0.47)
const GUMS := Color(0.3, 0.24, 0.26)
const TEETH := Color(0.85, 0.83, 0.78)
const WARNING := Color(0.85, 0.83, 0.78, 0.35)
const ALARM := Color(0.95, 0.6, 0.55, 0.95)
const DEEP := Color(0.45, 0.1, 0.12, 0.3)
const DRAWN_BACK := 7.0
const TOOTH := Vector2(10.0, 8.0)

var _shut := -1.0
var _shake := 0.0

@onready var _mouth: Mouth = get_parent()


func pose(shut: float, shake: float) -> void:
	if shut == _shut and shake == _shake:
		return
	_shut = shut
	_shake = shake
	queue_redraw()


func _draw() -> void:
	var half := _mouth.wide * Mouth.CELL * 0.5
	var deep := _mouth.throat * Mouth.CELL
	if deep > Mouth.LIFT:
		draw_rect(Rect2(-half, Mouth.LIFT, half * 2.0, deep - Mouth.LIFT), DEEP)
		if not _mouth.toothless:
			_row(Vector2(-half, deep), Vector2(half, deep), Vector2.UP)
			_row(Vector2(-half, Mouth.LIFT), Vector2(-half, deep), Vector2.RIGHT)
			_row(Vector2(half, Mouth.LIFT), Vector2(half, deep), Vector2.LEFT)
	if _mouth.reach > 0.0:
		var width := _mouth.jaws * Mouth.CELL * 0.5
		var far := _mouth.reach * Mouth.CELL
		draw_rect(Rect2(-width + _shake, -far, width * 2.0, far), WARNING if _shake == 0.0 else ALARM, false, 1.0)
		var out := far * (1.0 - _shut)
		if out > 1.0:
			var tip := -out + _shake
			draw_rect(Rect2(-width + TOOTH.y, tip + TOOTH.y, (width - TOOTH.y) * 2.0, out - TOOTH.y), GUMS)
			_row(Vector2(-width, tip + TOOTH.y), Vector2(width, tip + TOOTH.y), Vector2.UP)
			_row(Vector2(-width + TOOTH.y, tip), Vector2(-width + TOOTH.y, 0.0), Vector2.LEFT)
			_row(Vector2(width - TOOTH.y, tip), Vector2(width - TOOTH.y, 0.0), Vector2.RIGHT)
	var lip := lerpf(DRAWN_BACK, half, _shut)
	for side: float in [-1.0, 1.0]:
		var inner := side * (half - lip)
		draw_rect(Rect2(minf(inner, side * half), _shake * side, lip, Mouth.LIP), LIPS)
		draw_line(Vector2(inner, 1.0 + _shake * side), Vector2(side * half, 1.0 + _shake * side), TEETH if _shut >= 1.0 else GUMS, 2.0)


func _row(from: Vector2, to: Vector2, way: Vector2) -> void:
	var long := from.distance_to(to)
	var along := (to - from) / long
	for index in int(long / TOOTH.x):
		var at := from + along * index * TOOTH.x
		draw_colored_polygon(PackedVector2Array([at, at + along * TOOTH.x, at + along * TOOTH.x * 0.5 + way * TOOTH.y]), TEETH)
