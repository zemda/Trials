extends GorgonSnakeState
## its teeth are in the floor, it bites nobody now

const FLAT := Vector2(-1.0, 0.25)


func _enter() -> void:
	snake.left = snake.stunned_for if snake.is_stunned else snake.lies_for
	snake.gapes = 0.6 if snake.is_stunned else 0.25
	if snake.is_stunned:
		snake.looks = FLAT


func _transition() -> int:
	if snake.left > 0.0 or snake.sticks:
		return states.NONE
	return states.RISES if snake.rises_after and snake.is_stunned else states.FEELS


func _exit() -> void:
	snake.is_stunned = false
