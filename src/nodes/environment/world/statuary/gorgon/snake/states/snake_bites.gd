extends GorgonSnakeState
## down in one go, whoever still stands there is dead or wards it off

const OVER := Vector2(0.0, -16.0)

var _from := Vector2.ZERO


func _enter() -> void:
	snake.left = snake.falls_for
	_from = snake.head()


func update(_delta: float) -> void:
	var before := snake.head()
	var way := 1.0 - maxf(snake.left, 0.0) / snake.falls_for
	snake.goal = _from.lerp(snake.prey + OVER, way * way)
	snake.put_head(snake.goal)
	snake.catches_him(before, snake.goal)
	snake.light_mark(snake.left)


func _transition() -> int:
	return states.LIES if snake.left <= 0.0 else states.NONE


func _exit() -> void:
	snake.mark(false)
	if snake.left <= 0.0:
		snake.strike()
