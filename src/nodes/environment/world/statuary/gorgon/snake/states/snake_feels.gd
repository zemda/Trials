extends GorgonSnakeState
## its head hangs over him and swings


func _enter() -> void:
	snake.seek(0.9, 0.85)
	snake.wants_tension = 0.0
	snake.gapes = 0.0


func update(_delta: float) -> void:
	var swing := snake.swing()
	snake.goal = snake.him() + snake.hovers + Vector2(34.0 * swing, 14.0 * absf(swing))
	snake.looks = Vector2(-0.45 * swing, 1.0)
