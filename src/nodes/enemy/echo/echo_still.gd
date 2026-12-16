class_name EchoStill
extends Node2D
## While the player stands inside this box the echoes stop where they are and nothing is recorded, for a forced wait longer than the delay.

## Size in px; the node's position is the top-left corner.
@export var size := Vector2(64.0, 64.0)


func _ready() -> void:
	EchoDirector.of(self).add_still(self)


func contains(point: Vector2) -> bool:
	return Rect2(global_position, size).has_point(point)
