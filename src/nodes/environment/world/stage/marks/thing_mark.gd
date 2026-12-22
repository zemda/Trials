class_name ThingMark
extends ChalkMark
## Wants something brought to it.

@export var thing: Node2D
## px it may lie off
@export var reach := 20.0


func is_content(_player: Player) -> bool:
	return thing.global_position.distance_to(global_position) <= reach
