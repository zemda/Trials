class_name ChalkGround
extends Node2D
## The ground of a scene as far as anybody stood on it. Each piece is drawn in chalk as soon as one of them treads on it.

const CELL := 8.0
const CHALK := Color(0.886, 0.847, 0.769, 0.6)
const FEET := 3.0

## y of each piece by column and height
var _pieces: Dictionary[Vector2i, float] = {}
var _drawn_from: Dictionary[Vector2i, float] = {}
var _order: Array[Vector2i] = []
var _shown := 0


## when somebody comes over it, s from the start
func tread(at: Vector2, time: float) -> void:
	var piece := Vector2i(floori(at.x / CELL), roundi(at.y / CELL))
	_pieces[piece] = at.y + FEET
	_drawn_from[piece] = minf(_drawn_from.get(piece, INF), time)


## for their feet, in a room of its own
func body() -> StaticBody2D:
	_order.assign(_pieces.keys())
	_order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _drawn_from[a] < _drawn_from[b])
	var lines := PackedVector2Array()
	for piece in _order:
		lines.append(Vector2(piece.x * CELL - 2.0, _pieces[piece]))
		lines.append(Vector2((piece.x + 1) * CELL + 2.0, _pieces[piece]))
	var shape := CollisionShape2D.new()
	var ground := ConcavePolygonShape2D.new()
	ground.segments = lines
	shape.shape = ground
	var solid := StaticBody2D.new()
	# nothing else runs in there
	solid.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	solid.add_child(shape)
	return solid


func lowest() -> float:
	return _pieces.values().max() if not _pieces.is_empty() else -INF


func show_until(time: float) -> void:
	var before := _shown
	while _shown < _order.size() and _drawn_from[_order[_shown]] <= time:
		_shown += 1
	if _shown != before:
		queue_redraw()


func _draw() -> void:
	for i in _shown:
		var piece := _order[i]
		var y := _pieces[piece]
		var rough := (hash(piece) % 100) / 100.0
		draw_line(Vector2(piece.x * CELL, y + rough), Vector2((piece.x + 1) * CELL - 1.0 - rough, y + 0.6), CHALK, 1.6)
		if rough > 0.45:
			draw_line(Vector2(piece.x * CELL + 2.0, y + 2.6), Vector2((piece.x + rough) * CELL, y + 2.2), Color(CHALK, 0.28), 1.2)
