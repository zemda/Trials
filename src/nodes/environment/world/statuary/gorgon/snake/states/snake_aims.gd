extends GorgonSnakeState
## a shadow and dust on the spot, the head draws back over it

const BACK := Vector2(0.0, -200.0)


func _enter() -> void:
	snake.left = snake.aims
	snake.seek(2.4, 0.8)
	snake.wants_tension = 0.0
	snake.gapes = 1.0
	snake.mark(true)
	snake.goal = snake.prey + BACK
	snake.looks = Vector2.DOWN


func update(_delta: float) -> void:
	snake.light_mark(snake.left + snake.falls_for)


## the shadow stays until the teeth are there
func _exit() -> void:
	if snake.left > 0.0:
		snake.mark(false)


func _transition() -> int:
	return states.BITES if snake.left <= 0.0 else states.NONE
