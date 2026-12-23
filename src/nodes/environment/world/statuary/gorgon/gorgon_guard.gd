class_name GorgonGuard
extends Marker2D
## As long as he is on the ledge of the spot, one of the snakes that are named there hangs here, across the line of her look.
## It alone bites then. With its teeth in the ledge beside the round of the spot the line is free until her eyes shut again.

@export var spot: GorgonSpot
## from the place of the spot
@export var ledge := Rect2(-80.0, -120.0, 136.0, 128.0)

var snake: GorgonSnake


## her tick
func step(player: Player) -> void:
	var next := _next(player)
	if next != snake:
		if snake != null:
			snake.stop_guarding()
		snake = next
		if snake != null:
			snake.guard(global_position)
	if snake != null:
		snake.sticks = _bites_beside()


func leave() -> void:
	if snake != null:
		snake.stop_guarding()
	snake = null


## nothing thrown back from the spot comes past it
func bars(which: GorgonSpot) -> bool:
	return which == spot and snake != null and not (snake.sticks and snake.is_lying())


func _next(player: Player) -> GorgonSnake:
	if spot.is_used or player.is_dead or not ledge.has_point(spot.to_local(player.global_position)):
		return null
	if snake != null and not snake.is_stone:
		return snake
	for one in spot.snakes:
		if not one.is_stone:
			return one
	return null


func _bites_beside() -> bool:
	return snake.to_global(snake.prey).x < spot.global_position.x - spot.radius
