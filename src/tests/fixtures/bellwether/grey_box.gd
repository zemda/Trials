@tool
extends CollisionObject2D
## floor or killer, only for grey rooms

const FLOOR := [Color(0.24, 0.27, 0.28), Color(0.72, 0.8, 0.8)]
const KILLS := [Color(0.3, 0.05, 0.05), Color(1.0, 0.3, 0.24)]

@export var shown := true
@export var size := Vector2(64, 64):
	set(value):
		size = value
		queue_redraw()


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = size * 0.5
	add_child(shape)


func _draw() -> void:
	if not shown:
		return
	var look: Array = KILLS if _kills() else FLOOR
	draw_rect(Rect2(Vector2.ZERO, size), look[0])
	if _kills():
		for y in range(0, int(size.y), 16):
			draw_line(Vector2(0, y + 16), Vector2(size.x, y), Color(look[1], 0.5), 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), look[1], false, 3.0)


func _kills() -> bool:
	return is_class("Area2D")
