@abstract
class_name ChalkMark
extends Node2D

## how far from its middle he still stands on it
@export var half_width := 20.0

var is_asked_for := false


func holds(player: Player) -> bool:
	var away := player.global_position - global_position
	return player.is_on_floor() and absf(away.x) <= half_width and absf(away.y) < 8.0


@abstract func is_content(player: Player) -> bool


func forget() -> void:
	pass
