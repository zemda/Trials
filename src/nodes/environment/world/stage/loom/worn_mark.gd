class_name WornMark
extends StandMark
## Wants him to stand there in it: whoever comes another way passes it.

@export var costume: Costume


func is_content(player: Player) -> bool:
	return costume.is_on_him() and super(player)
