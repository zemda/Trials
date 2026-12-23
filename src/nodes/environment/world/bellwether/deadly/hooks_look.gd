@tool
class_name HooksLook
extends HungLook
## Chains full of hooks, length under length, as high as the box.

@export var art: Texture2D
## lengths side by side in the picture, the last one is the lower end
@export var lengths := 4
## px that they stand out of the box to the left
@export var out := 6.0


func _draw() -> void:
	var size := Vector2(art.get_width() / float(lengths), art.get_height())
	var place := Rect2(Vector2(-out, -size.y), size)
	var which := lengths - 1
	var dice := hash(Vector2i(global_position))
	while place.end.y > -box.y:
		# the uppermost is cut where the box is over
		var cut := maxf(-box.y - place.position.y, 0.0)
		var part := Rect2(which * size.x, cut, size.x, size.y - cut)
		draw_texture_rect_region(art, Rect2(place.position + Vector2(0.0, cut), part.size), part)
		place.position.y -= size.y
		dice = hash(dice)
		which = (which + 1 + dice % (lengths - 2)) % (lengths - 1) if which < lengths - 1 else dice % (lengths - 1)
	_draw_chain(box.x * 0.5, -box.y)
