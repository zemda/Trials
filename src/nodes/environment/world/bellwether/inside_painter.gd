class_name InsidePainter
extends RefCounted

const DOOR: Texture2D = preload("res://assets/sprites/world/bellwether/inside/door.svg")
const DOOR_LIT: Texture2D = preload("res://assets/sprites/world/bellwether/inside/door_lit.svg")
const DOOR_SHUT: Texture2D = preload("res://assets/sprites/world/bellwether/inside/door_shut.svg")
const LIGHT: Texture2D = preload("res://assets/sprites/world/bellwether/inside/light.svg")
const PORCH: Texture2D = preload("res://assets/sprites/world/bellwether/inside/porch.svg")
const STRUT: Texture2D = preload("res://assets/sprites/world/bellwether/inside/strut.svg")
const HATCH: Texture2D = preload("res://assets/sprites/world/bellwether/inside/hatch.svg")
const FRAME: Texture2D = preload("res://assets/sprites/world/bellwether/inside/frame.svg")
const HOLE: Texture2D = preload("res://assets/sprites/world/bellwether/inside/hole.svg")
const LIPS: Texture2D = preload("res://assets/sprites/world/bellwether/inside/lips.svg")
const BACK: Texture2D = preload("res://assets/sprites/world/bellwether/inside/back.svg")
const FLOOR: Texture2D = preload("res://assets/sprites/world/bellwether/inside/floor.svg")
const CEILING: Texture2D = preload("res://assets/sprites/world/bellwether/inside/ceiling.svg")
const POST: Texture2D = preload("res://assets/sprites/world/bellwether/inside/post.svg")

# the roofs have the same
const EDGE := Color(0.78, 0.86, 0.84)
# outer foot of the opening in the picture
const SILL := Vector2(14.0, 58.0)
# where the boards of the porch end, weed hangs beyond
const PORCH_END := 130.0
const STRUT_AT := Vector2(-5.0, 6.0)
const BEAM := 5.0
const JAMB := 6.0


func room(canvas: CanvasItem, half: float, top: float, floor_y: float, open: float) -> void:
	var seen := Color(1.0, 1.0, 1.0, open)
	_middle(canvas, BACK, Rect2(-half, top, half * 2.0, floor_y - top), BACK.get_height() - floor_y + top, seen)
	for x: float in [-half, half - POST.get_width()]:
		canvas.draw_texture_rect_region(POST, Rect2(x, top, POST.get_width(), floor_y - HouseInside.DOOR - top), Rect2(0.0, 0.0, POST.get_width(), floor_y - HouseInside.DOOR - top), seen)
	_middle(canvas, CEILING, Rect2(-half, top - BEAM, half * 2.0, CEILING.get_height()), 0.0, seen)
	_middle(canvas, FLOOR, Rect2(-half, floor_y, half * 2.0, FLOOR.get_height()), 0.0, seen)


## side -1 left, 1 right
func end_wall(canvas: CanvasItem, side: float, half: float, floor_y: float, porch: float, shut: bool, lit: bool, carries: bool) -> void:
	canvas.draw_set_transform(Vector2(side * half, floor_y), 0.0, Vector2(side, 1.0))
	if porch > 0.0:
		canvas.draw_texture(STRUT, STRUT_AT)
		canvas.draw_texture_rect_region(PORCH, Rect2(0.0, 0.0, porch + PORCH.get_width() - PORCH_END, PORCH.get_height()), Rect2(PORCH_END - porch, 0.0, porch + PORCH.get_width() - PORCH_END, PORCH.get_height()))
		if carries:
			canvas.draw_rect(Rect2(0.0, 0.0, porch, 2.0), EDGE)
	var shines := lit and porch > 0.0 and not shut
	canvas.draw_texture(DOOR_SHUT if shut else (DOOR_LIT if shines else DOOR), -SILL)
	if shines:
		var reach := minf(porch, LIGHT.get_width())
		canvas.draw_texture_rect_region(LIGHT, Rect2(0.0, -LIGHT.get_height(), reach, LIGHT.get_height()), Rect2(0.0, 0.0, reach, LIGHT.get_height()))
	canvas.draw_set_transform(Vector2.ZERO)


func hatch(canvas: CanvasItem, from: float, wide: float, deep: float, broken: bool, carries: bool) -> void:
	if broken:
		_middle(canvas, HOLE, Rect2(from, -1.0, wide, HOLE.get_height()), 0.0, Color.WHITE)
		var lip := LIPS.get_width() * 0.5
		canvas.draw_texture_rect_region(LIPS, Rect2(from, 0.0, lip, LIPS.get_height()), Rect2(0.0, 0.0, lip, LIPS.get_height()))
		canvas.draw_texture_rect_region(LIPS, Rect2(from + wide - lip, 0.0, lip, LIPS.get_height()), Rect2(lip, 0.0, lip, LIPS.get_height()))
	else:
		_middle(canvas, HATCH, Rect2(from, 0.0, wide, deep + 2.0), 0.0, Color.WHITE)
	for i in 2:
		canvas.draw_texture_rect_region(FRAME, Rect2(from - JAMB + i * (wide + JAMB), 0.0, JAMB, FRAME.get_height()), Rect2(i * JAMB, 0.0, JAMB, FRAME.get_height()))
	if carries and not broken:
		canvas.draw_rect(Rect2(from, 0.0, wide, 2.0), EDGE)


# as much of the middle of a long picture as it takes
func _middle(canvas: CanvasItem, art: Texture2D, place: Rect2, from: float, seen: Color) -> void:
	canvas.draw_texture_rect_region(art, place, Rect2((art.get_width() - place.size.x) * 0.5, from, place.size.x, place.size.y), seen)
