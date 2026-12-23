@tool
class_name WaterStand
extends Node2D
## A picture whose foot is where the node is, and its image in the water.

@export var art: Texture2D
## px from the left edge of the picture to its place
@export var middle := 0.0
## off for what stands on land
@export var mirrored := true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_instance_shader_parameter(HouseFigure.WATERLINE, WalkingHouse.water())


func _draw() -> void:
	var place := Rect2(Vector2(-middle, -art.get_height()), art.get_size())
	if mirrored:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, -1.0))
		draw_texture_rect(art, place, false, HousePainter.MIRRORED)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(art, place, false, HousePainter.BODY)
