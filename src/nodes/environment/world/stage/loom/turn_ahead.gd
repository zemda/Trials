class_name TurnAhead
extends Node2D
## It is still light, and what turns the set over is starting already.

signal comes

@export var house: TurnedSet


func _ready() -> void:
	house.stage.knocked.connect(_on_knocked)


func _on_knocked(count: int) -> void:
	if count == 1 and house.stage.cast.is_ending and not house.is_turned:
		comes.emit()
