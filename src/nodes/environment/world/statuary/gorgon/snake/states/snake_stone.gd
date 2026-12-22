extends GorgonSnakeState
## one can stand on its neck


func _enter() -> void:
	snake.stiffen()
	snake.set_solid(true)


func _exit() -> void:
	snake.set_solid(false)
