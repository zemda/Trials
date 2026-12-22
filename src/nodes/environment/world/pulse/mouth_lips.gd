class_name MouthLips
extends MouthLook
## two lips slide out of the ground over the pit

## the tip at its right end
@export var lip: Texture2D
@export var pit: Texture2D
## px of the lip above the way he runs on
@export var above := 2.0


func _draw() -> void:
	var half := _mouth.wide * Mouth.CELL * 0.5
	draw_texture(pit, Vector2(-pit.get_width() * 0.5, 0.0))
	var out := roundf(lerpf(DRAWN_BACK, half, _shut))
	var part := Rect2(lip.get_width() - out, 0.0, out, lip.get_height())
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(side * half, _shake * side), 0.0, Vector2(-side, 1.0))
		draw_texture_rect_region(lip, Rect2(Vector2(0.0, -above), part.size), part)
