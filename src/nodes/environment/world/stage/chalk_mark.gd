@abstract
class_name ChalkMark
extends Node2D
## The place of a scene. What it asks for ends a take, so does X on it.

## how far from its middle he still stands on it
@export var half_width := 20.0

## X was pressed away from it, the light shows where
var is_asked_for := false


func holds(player: Player) -> bool:
	var away := player.global_position - global_position
	return player.is_on_floor() and absf(away.x) <= half_width and absf(away.y) < 8.0


## asked every tick, true in the one it has got what it asks for
@abstract func is_content(player: Player) -> bool


func forget() -> void:
	pass
