@tool
class_name GibbetLook
extends HungLook
## A cage on a chain, it turns to and fro with him who is in it.

# rad/s, and how much of a turn is the wind's
const TURNS := 0.7
const WIND := 0.35
const RUNG := 13.0

@export var art: Texture2D
## pictures side by side, from turned left to turned right
@export var turns := 17
## px in one of them where the box has its lower left corner
@export var corner := Vector2(6, 64)
## px from the upper edge of the picture down to its ring
@export var ring := 14.0

var _turn := 0


func _sway() -> void:
	super()
	var x := global_position.x
	var way := sin(_clock * TURNS + x) * (1.0 - WIND) + Breeze.at(x) * WIND + _shaken * sin(_clock * RUNG)
	var turn := roundi((clampf(way, -1.0, 1.0) * 0.5 + 0.5) * (turns - 1))
	if turn != _turn:
		_turn = turn
		queue_redraw()


func _draw() -> void:
	var size := Vector2(art.get_width() / float(turns), art.get_height())
	_draw_chain(box.x * 0.5, ring - corner.y)
	draw_texture_rect_region(art, Rect2(-corner, size), Rect2(Vector2(_turn * size.x, 0.0), size))
