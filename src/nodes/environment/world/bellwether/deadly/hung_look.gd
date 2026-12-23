@tool
@abstract
class_name HungLook
extends SweepLook
## Hangs from above and swings from there.

## one length of chain, over what it holds
@export var link: Texture2D


func _sway() -> void:
	var off := _off(global_position.x)
	position.x = off
	skew = -off / (box.y + chain)


func _draw_chain(x: float, from: float) -> void:
	var size := link.get_size()
	var y := from
	while y > -box.y - chain:
		y -= size.y
		draw_texture(link, Vector2(x - size.x * 0.5, y))
