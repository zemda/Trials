extends GorgonSnakeState


func _enter() -> void:
	snake.wants_tension = 0.0
	snake.gapes = 0.5
	snake.looks = Vector2(-1.0, 0.3)
	snake.seek(2.2, 0.85)
