class_name ShuttleGamble
extends Gamble
## an empty shuttle that lies open beside the way: the next clack shoots it, two lamps show where to

const CASE := Color(0.5, 0.5, 0.5)
const INSIDE := Color(0.14, 0.14, 0.14)
const DIM := Color(0.34, 0.34, 0.34)
const LAMP := Vector2(30.0, -34.0)

@export var clock: WarpClock
## seconds it gives him at least, else it waits for the clack after
@export var shortest := 0.7

var _lean := 0.0


func _play() -> void:
	var left := clock.seconds_to_clack()
	while left < shortest:
		left += clock.beat
	fuse = left
	super()


func _point(lean: float) -> void:
	_lean = lean
	queue_redraw()


func _draw() -> void:
	var floor_y := mouth.y * TILE / 4.0
	draw_colored_polygon(PackedVector2Array([Vector2(-26, floor_y - 8), Vector2(-14, floor_y - 14), Vector2(14, floor_y - 14), Vector2(26, floor_y - 8), Vector2(14, floor_y), Vector2(-14, floor_y)]), CASE)
	draw_rect(Rect2(-13, floor_y - 12, 26, 6), INSIDE)
	var forward := signf(ahead.x)
	_draw_lamp(Vector2(-forward * LAMP.x, LAMP.y), -_lean, false)
	_draw_lamp(Vector2(forward * LAMP.x, LAMP.y), _lean, true)


# a flag behind him, the gallery and its shutter before him
func _draw_lamp(at: Vector2, share: float, gallery: bool) -> void:
	var light := DIM.lerp(Color.WHITE, clampf(share * 4.0, 0.0, 1.0))
	draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), INSIDE)
	draw_rect(Rect2(at - Vector2(11.5, 11.5), Vector2(23, 23)), light, false, 1.0)
	if gallery:
		draw_rect(Rect2(at + Vector2(-9, 4), Vector2(18, 3)), light)
		for x: float in [1.0, 5.0]:
			draw_rect(Rect2(at + Vector2(x, -8), Vector2(2, 12)), light)
	else:
		draw_rect(Rect2(at + Vector2(-5, -8), Vector2(2, 16)), light)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -8), at + Vector2(8, -4), at + Vector2(-3, 0)]), light)
