@tool
extends Node2D
## its place is the hip


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0.0, 14.0), Color(0.92, 0.9, 0.84), 2.0)
	draw_line(Vector2(0.0, 14.0), Vector2(4.0, 14.0), Color(0.92, 0.9, 0.84), 2.0)
