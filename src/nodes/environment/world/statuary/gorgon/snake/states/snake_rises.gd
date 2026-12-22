extends GorgonSnakeState
## up with the hiss, and still for as long as she looks


func _enter() -> void:
	snake.wants_tension = 1.0
	snake.gapes = 0.5
	snake.seek(1.5, 0.9)
