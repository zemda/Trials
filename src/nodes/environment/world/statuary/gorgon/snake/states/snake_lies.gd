extends GorgonSnakeState
## its teeth are in the floor, it bites nobody now


func _enter() -> void:
	snake.left = snake.lies_for
	snake.gapes = 0.25


func _transition() -> int:
	return states.FEELS if snake.left <= 0.0 else states.NONE
