extends GorgonSnakeState


func _enter() -> void:
	snake.wants_tension = 1.0
	snake.gapes = 0.5
	snake.seek(1.5, 0.9)
