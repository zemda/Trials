class_name LookShade
extends Node2D
## Whoever stands behind this is out of sight of a mask. Its place is the middle of its foot.

static var all: Array[LookShade] = []

@export var size := Vector2(18.0, 46.0)
## px of shade behind it, 0 for no end
@export_range(0.0, 2048.0, 8.0) var length := 64.0
## its near side already stops the light, he can walk past in front of it
@export var is_pillar := false


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func box() -> Rect2:
	return Rect2(global_position - Vector2(size.x * 0.5, size.y), size)
