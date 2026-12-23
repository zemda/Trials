class_name LoomSketch
extends Node2D
## Shows the edges of the cloth: what is sewn, what of it already carries and how high he has to be to sew.

const FINE := Vector2(0.5, 0.5)

## what is sewn and carries, on the grid of half px
@export var yarn: StyleBox
## what is sewn over a strip that is not woven yet
@export var loose := Color(0.95, 0.93, 0.86)
@export var pale := Color(0.62, 0.58, 0.5)
## ends of a hole no small weaver gets over
@export var frayed := Color(0.6, 0.4, 0.86)
## how far each thread of a torn hem reaches into the hole and hangs down
@export var threads: PackedVector2Array = [Vector2(7, 19), Vector2(3, 11), Vector2(9, 14), Vector2(4, 8)]

var _cloth: LoomCloth


func _ready() -> void:
	# the cloth is ready after its children
	_join.call_deferred()


func _join() -> void:
	_cloth = owner
	for edge in _cloth.edges:
		edge.changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _cloth == null:
		return
	for k in _cloth.edges.size():
		var y := -k * _cloth.strip * _cloth.cell
		var edge := _cloth.edges[k]
		for run in edge.runs():
			var from := run.x * ClothEdge.CELL
			var to := run.y * ClothEdge.CELL
			if edge.holds or _cloth.sinks:
				_draw_yarn(from, to, y)
			else:
				draw_dashed_line(Vector2(from, y + 2.0), Vector2(to, y + 2.0), loose, 2.0, 5.0)
		if k == 0:
			_draw_tear(edge.runs())
		elif _cloth.frays_from > 0.0:
			_draw_frays(edge.runs(), y)
		if k > 0 and _cloth.sewn_from > 0:
			var line := y + (_cloth.strip - _cloth.sewn_from) * _cloth.cell
			draw_dashed_line(Vector2(0.0, line), Vector2(_cloth.extent().x, line), pale, 1.0, 9.0)


## at the posts it runs on behind them
func _draw_yarn(from: float, to: float, y: float) -> void:
	var near := from - ClothEdge.CELL if from <= 0.0 else from
	var far := to + ClothEdge.CELL if to >= _cloth.extent().x else to
	draw_set_transform(Vector2(near, y), 0.0, FINE)
	draw_style_box(yarn, Rect2(Vector2.ZERO, Vector2(far - near, 4.0) / FINE))
	draw_set_transform(Vector2.ZERO)


## threads hang into the hole of the hem from both sides
func _draw_tear(sewn: Array[Vector2i]) -> void:
	for i in sewn.size() - 1:
		for side in 2:
			var from := (sewn[i].y if side == 0 else sewn[i + 1].x) * ClothEdge.CELL
			var way := 1.0 if side == 0 else -1.0
			for k in threads.size():
				var at := Vector2(from, 5.0 + k * 6.0)
				var bend := at + Vector2(way * threads[k].x, 2.0)
				draw_polyline([at, bend, bend + Vector2(way * 2.0, threads[k].y)], pale, 1.0)


func _draw_frays(sewn: Array[Vector2i], y: float) -> void:
	for i in sewn.size() - 1:
		var near := sewn[i].y * ClothEdge.CELL
		var far := sewn[i + 1].x * ClothEdge.CELL
		if far - near < _cloth.frays_from:
			continue
		for k in 3:
			var hangs := Vector2(1.0 + k, 11.0 - k * 3.0)
			draw_line(Vector2(near - k * 3.0, y + 3.0), Vector2(near - k * 3.0, y + 3.0) + hangs, frayed, 1.0)
			draw_line(Vector2(far + k * 3.0, y + 3.0), Vector2(far + k * 3.0 - hangs.x, y + 3.0 + hangs.y), frayed, 1.0)
