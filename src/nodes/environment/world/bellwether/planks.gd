@tool
class_name Planks
extends StaticBody2D
## a plank floor he jumps up through, grey

const STONE := Color(0.24, 0.27, 0.28)
const LINE := Color(0.72, 0.8, 0.8)
const BOARD := 16.0

## px from its left end, the floor on top
@export var size := Vector2(64.0, 8.0):
	set(value):
		size = value
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_node_ready():
		return
	var box := RectangleShape2D.new()
	box.size = size
	var shape := get_child(0) as CollisionShape2D
	shape.shape = box
	shape.position = size * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), STONE)
	draw_rect(Rect2(0.0, 0.0, size.x, 2.0), LINE)
	for i in range(1, ceili(size.x / BOARD)):
		draw_line(Vector2(i * BOARD, 2.0), Vector2(i * BOARD, size.y), LINE, 1.0)
