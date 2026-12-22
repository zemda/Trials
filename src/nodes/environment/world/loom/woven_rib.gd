@tool
class_name WovenRib
extends StaticBody2D
## A hard piece in the picture that hangs over the floor of a strip. Closed from below and from the sides, who comes from over it falls through. Its place is its lower left end.

@export_range(1.0, 40.0) var tiles := 5.0:
	set(value):
		tiles = value
		queue_redraw()
@export_range(1.0, 7.0) var height := 3.0:
	set(value):
		height = value
		queue_redraw()
@export var thread := Color(0.92, 0.9, 0.84)

@onready var _shapes: Array[CollisionShape2D] = [$Under, $Left, $Right]


func _ready() -> void:
	var half := Vector2(tiles, height) * 8.0
	var middle := Vector2(half.x, -half.y)
	for i in 3:
		var box := RectangleShape2D.new()
		box.size = Vector2((half.y if i > 0 else half.x) * 2.0 - 2.0, 4.0)
		_shapes[i].shape = box
	_shapes[0].position = middle + Vector2(0.0, half.y - 2.0)
	_shapes[1].position = middle - Vector2(half.x - 2.0, 0.0)
	_shapes[2].position = middle + Vector2(half.x - 2.0, 0.0)


func _draw() -> void:
	var to := Vector2(tiles, -height) * 16.0
	draw_rect(Rect2(0.0, -5.0, to.x, 5.0), thread)
	for x: float in [1.0, to.x - 1.0]:
		draw_line(Vector2(x, 0.0), Vector2(x, to.y), thread, 2.0)
	# crossed threads, it is hard
	var steps := roundi(tiles)
	for i in steps:
		var from := to.x * i / steps
		var next := to.x * (i + 1) / steps
		draw_line(Vector2(from, -5.0), Vector2(next, -5.0 - 16.0), thread, 1.0)
		draw_line(Vector2(next, -5.0), Vector2(from, -5.0 - 16.0), thread, 1.0)
	draw_line(Vector2(0.0, -21.0), Vector2(to.x, -21.0), thread, 1.0)
