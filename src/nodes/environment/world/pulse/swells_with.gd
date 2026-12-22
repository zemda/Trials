class_name SwellsWith
extends Sprite2D
## one long skin that rises with a cushion and never gets longer or shorter

@export var cushion: Node2D


func _process(_delta: float) -> void:
	scale.y = cushion.scale.y
