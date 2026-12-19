class_name EchoStill
extends Node2D

## Size in px, position is the top-left corner
@export var size := Vector2(64.0, 64.0)


func _ready() -> void:
	EchoDirector.of(self).add_still(self)


func contains(point: Vector2) -> bool:
	return Rect2(global_position, size).has_point(point)
