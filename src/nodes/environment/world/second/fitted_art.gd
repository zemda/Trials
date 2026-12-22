class_name FittedArt
extends Control

## the point of the picture that lies on the piece's origin, 0 to 1
@export var hangs_by := Vector2(0.5, 0.5)


func fit(extent: Vector2) -> void:
	size = extent
	position = -extent * hangs_by


func stand(whole: bool) -> void:
	visible = whole
