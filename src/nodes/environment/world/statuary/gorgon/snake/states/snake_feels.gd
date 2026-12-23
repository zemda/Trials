extends GorgonSnakeState
## its head hangs over him and swings


func _enter() -> void:
	snake.seek(1.6 if snake.guards else 0.9, 0.85)
	snake.wants_tension = 0.0
	snake.gapes = 0.35 if snake.guards else 0.0


func update(_delta: float) -> void:
	var swing := snake.swing()
	if snake.guards:
		snake.goal = snake.post + Vector2(3.0, 5.0) * swing
		snake.looks = Vector2(-1.0, 0.3)
		return
	snake.goal = snake.him() + snake.hovers + Vector2(34.0 * swing, 14.0 * absf(swing))
	snake.looks = Vector2(-0.45 * swing, 1.0)
