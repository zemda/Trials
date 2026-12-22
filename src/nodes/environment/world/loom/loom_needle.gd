extends Node2D
## a bone needle, its point is its place


func _draw() -> void:
	draw_line(Vector2(0.0, -15.0), Vector2.ZERO, Color.WHITE, 2.0)
	draw_line(Vector2(0.0, -15.0), Vector2(-5.0, -20.0), Color(0.75, 0.72, 0.68), 1.0)
