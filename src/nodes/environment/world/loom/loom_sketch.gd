class_name LoomSketch
extends Node2D
## Shows the edges of the cloth: what is sewn, what of it already carries, how high he has to be to sew, and a needle that sews over him.

@export var white := Color(1.0, 0.98, 0.92)
## what is sewn over a strip that is not woven yet
@export var loose := Color(0.95, 0.93, 0.86)
@export var pale := Color(0.62, 0.58, 0.5)
## ends of a hole no small weaver gets over
@export var frayed := Color(0.6, 0.4, 0.86)
## how far each thread of a torn hem reaches into the hole and hangs down
@export var threads: PackedVector2Array = [Vector2(7, 19), Vector2(3, 11), Vector2(9, 14), Vector2(4, 8)]
## px the needle waits over the edge
@export var lift := 13.0

var _dip := 0.0
var _cloth: LoomCloth
var _player: Player

@onready var _needle: Node2D = $Needle


func _ready() -> void:
	_player = GameManager.get_player()
	# the cloth is ready after its children
	_join.call_deferred()


func _join() -> void:
	_cloth = owner
	for edge in _cloth.edges:
		edge.changed.connect(queue_redraw)
	queue_redraw()


func _process(delta: float) -> void:
	if _cloth == null:
		return
	var level := _cloth.his_level()
	_needle.visible = _cloth.sewn_from > 0 and not _cloth.sinks and level >= 0 and level < _cloth.ways.size()
	if not _needle.visible:
		return
	var at := _cloth.to_local(_player.global_position) - _cloth.corner()
	_dip = move_toward(_dip, float(_cloth.sews), delta / 0.07)
	_needle.position = Vector2(_cloth.needle_over(at.x), -(level + 1) * _cloth.strip * _cloth.cell - lift * (1.0 - _dip))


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
				draw_rect(Rect2(from, y, to - from, 4.0), white)
			else:
				draw_dashed_line(Vector2(from, y + 2.0), Vector2(to, y + 2.0), loose, 2.0, 5.0)
		if k == 0:
			_draw_tear(edge.runs())
		elif _cloth.frays_from > 0.0:
			_draw_frays(edge.runs(), y)
		if k > 0 and _cloth.sewn_from > 0:
			var line := y + (_cloth.strip - _cloth.sewn_from) * _cloth.cell
			draw_dashed_line(Vector2(0.0, line), Vector2(_cloth.extent().x, line), pale, 1.0, 9.0)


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
