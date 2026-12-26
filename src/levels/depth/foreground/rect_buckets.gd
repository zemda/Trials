class_name RectBuckets
extends RefCounted

const SIDE := 128.0
# a rect over more buckets than this stays in a plain list
const WIDE := 64

var _buckets: Dictionary[Vector2i, Array] = {}
var _wide: Array[Rect2] = []


func add(rect: Rect2) -> void:
	if not rect.position.is_finite():
		return
	var spanned := _buckets_of(rect)
	if spanned.get_area() > WIDE:
		_wide.append(rect)
		return
	for x in range(spanned.position.x, spanned.end.x):
		for y in range(spanned.position.y, spanned.end.y):
			if not _buckets.has(Vector2i(x, y)):
				_buckets[Vector2i(x, y)] = []
			_buckets[Vector2i(x, y)].append(rect)


func intersects(area: Rect2) -> bool:
	var spanned := _buckets_of(area)
	for x in range(spanned.position.x, spanned.end.x):
		for y in range(spanned.position.y, spanned.end.y):
			if _buckets.has(Vector2i(x, y)) and _buckets[Vector2i(x, y)].any(area.intersects):
				return true
	return _wide.any(area.intersects)


static func _buckets_of(rect: Rect2) -> Rect2i:
	var first := Vector2i((rect.position / SIDE).floor())
	return Rect2i(first, Vector2i((rect.end / SIDE).floor()) - first + Vector2i.ONE)
