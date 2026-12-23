class_name SwellsWith
extends Sprite2D

@export var cushion: Node2D


func _process(_delta: float) -> void:
	scale.y = cushion.scale.y
