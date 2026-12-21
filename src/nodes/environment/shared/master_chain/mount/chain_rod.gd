class_name ChainRod
extends Node2D

@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()

@export var spacing := 6.0:
	set(value):
		spacing = maxf(value, 1.0)
		queue_redraw()

@export var length := 0.0:
	set(value):
		length = value
		queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var left := -texture.get_width() * 0.5
	var top := -spacing
	while top >= -length:
		draw_texture(texture, Vector2(left, top))
		top -= spacing
