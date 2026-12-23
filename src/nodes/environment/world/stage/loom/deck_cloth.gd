@tool
class_name DeckCloth
extends Node2D
## What a woven deck looks like: linen with tassels on two ropes. Child of its deck, as wide as that.

const PERIOD := 128.0
const PIECE := 16.0
const ROPE := 5.0

@export var cloth: Texture2D
## the same where a light stands under it
@export var lit: Texture2D
@export var rope: Texture2D
@export var knot: Texture2D
@export var rope_tint := Color(0.5, 0.46, 0.52)
## px from the left end to the light under it, and how far that carries
@export var light_at := 0.0:
	set(value):
		light_at = value
		queue_redraw()
@export var light_reach := 0.0:
	set(value):
		light_reach = value
		queue_redraw()


func _draw() -> void:
	var deck := get_parent() as WovenDeck
	if deck == null:
		return
	var wide := deck.tiles * 16.0
	for x: float in [ROPE, wide - ROPE]:
		draw_set_transform(Vector2(x + ROPE / 2.0, -deck.hangs), PI / 2.0)
		draw_texture_rect(rope, Rect2(0.0, 0.0, deck.hangs, ROPE), true, rope_tint)
	draw_set_transform(Vector2.ZERO)
	var x := 0.0
	while x < wide:
		_piece(cloth, x, minf(PIECE, wide - x), Color.WHITE, Color.WHITE)
		if light_reach > 0.0:
			_piece(lit, x, minf(PIECE, wide - x), _light(x), _light(x + PIECE))
		x += PIECE
	for at: float in [ROPE, wide - ROPE]:
		draw_texture(knot, Vector2(at, 2.0) - knot.get_size() / 2.0)


func _piece(from: Texture2D, x: float, wide: float, left: Color, right: Color) -> void:
	var tall := from.get_height() * PERIOD / from.get_width()
	var u := fposmod(x, PERIOD) / PERIOD
	var to := u + wide / PERIOD
	draw_polygon([Vector2(x, 0.0), Vector2(x + wide, 0.0), Vector2(x + wide, tall), Vector2(x, tall)], [left, right, right, left],
		[Vector2(u, 0.0), Vector2(to, 0.0), Vector2(to, 1.0), Vector2(u, 1.0)], from)


func _light(x: float) -> Color:
	return Color(1.0, 1.0, 1.0, exp(-absf(x - light_at) / light_reach))
