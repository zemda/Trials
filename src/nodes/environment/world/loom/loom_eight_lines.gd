class_name LoomEightLines
extends Node2D
## who made him, eight thin legs behind him

const HIP := Vector2(0.0, -34.0)

## from the left end to the right one
@export var upper: Texture2D
@export var lower: Texture2D

var _share := 0.0


func rise(share: float) -> void:
	if share == _share:
		return
	_share = share
	queue_redraw()


func _draw() -> void:
	if _share == 0.0:
		return
	for i in 8:
		var side := -1.0 if i < 4 else 1.0
		var out := 14.0 + 15.0 * (i % 4)
		var knee := HIP + Vector2(side * out, -46.0 + 9.0 * (i % 4))
		var foot := Vector2(side * (out * 1.9 + 8.0), 3.0)
		_grow(lower, knee, foot, clampf(_share * 2.0 - 1.0, 0.0, 1.0))
		_grow(upper, HIP, knee, minf(_share * 2.0, 1.0))


func _grow(part: Texture2D, from: Vector2, to: Vector2, share: float) -> void:
	var size := part.get_size()
	var way := to - from
	var seen := Vector2(size.x * share, size.y)
	draw_set_transform(from, way.angle(), Vector2(way.length() / size.x, signf(way.x)))
	draw_texture_rect_region(part, Rect2(Vector2(0.0, -size.y * 0.5), seen), Rect2(Vector2.ZERO, seen))
