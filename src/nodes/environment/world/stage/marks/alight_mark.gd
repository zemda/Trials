class_name AlightMark
extends ChalkMark
## Wants him to come down there, the take is over with the step he lands on.

## px up from here that belong to it too
@export var high := 8.0
## only who wears it is asked
@export var costume: Costume


func holds(player: Player) -> bool:
	var away := player.global_position - global_position
	return player.is_on_floor() and absf(away.x) <= half_width and away.y < 8.0 and away.y >= -high


func is_content(player: Player) -> bool:
	return holds(player) and (costume == null or costume.is_on_him())
