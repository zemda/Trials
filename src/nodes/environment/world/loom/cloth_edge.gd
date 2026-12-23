class_name ClothEdge
extends RefCounted
## One white edge of the cloth. Where it is sewn it carries, elsewhere one falls through.

signal changed

## px of a piece
const CELL := 4.0

## it carries only once the strip under it is beaten tight
var holds := false:
	set(value):
		holds = value
		_lay()
## px at both ends nobody can take
var shore := 0.0
var _sewn := PackedByteArray()
var _body: PhysicsBody2D
var _from := Vector2.ZERO
var _lines: Array[CollisionShape2D] = []


func _init(body: PhysicsBody2D, from: Vector2, length: float) -> void:
	_body = body
	_from = from
	_sewn.resize(ceili(length / CELL))


## px from its left end
func sew(from: float, to: float) -> void:
	_fill(from, to, 1)


func clear() -> void:
	_fill(0.0, _sewn.size() * CELL, 0)


## somebody takes what lies between two global x
func unpick(from: float, to: float) -> void:
	_fill(maxf(minf(from, to) - _left(), shore), minf(maxf(from, to) - _left(), _sewn.size() * CELL - shore), 0)


## global x of the near and far side of the next hole at least this wide, INF when there is none
func gap_ahead(x: float, way: float, wide: float) -> Vector2:
	var sewn := runs()
	var found := Vector2(INF, INF)
	for i in sewn.size() - 1:
		var hole := Vector2(sewn[i].y, sewn[i + 1].x) * CELL + Vector2.ONE * _left()
		if hole.y - hole.x < wide:
			continue
		if way > 0.0 and hole.x > x:
			return hole
		if way < 0.0 and hole.y < x:
			found = Vector2(hole.y, hole.x)
	return found


## global x of its end on that side
func ends_at(way: float) -> float:
	return _left() + (_sewn.size() * CELL if way > 0.0 else 0.0)


func sew_whole() -> void:
	sew(0.0, _sewn.size() * CELL)


## first piece and the one after the last
func runs() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var from := _sewn.find(1)
	while from >= 0:
		var to := _sewn.find(0, from)
		to = _sewn.size() if to < 0 else to
		found.append(Vector2i(from, to))
		from = _sewn.find(1, to) if to < _sewn.size() else -1
	return found


func is_sewn(at: float) -> bool:
	var piece := floori(at / CELL)
	return piece >= 0 and piece < _sewn.size() and _sewn[piece] == 1


func _left() -> float:
	return _body.global_position.x + _from.x


func _fill(from: float, to: float, value: int) -> void:
	var is_new := false
	for i in range(maxi(floori(from / CELL), 0), mini(ceili(to / CELL), _sewn.size())):
		if _sewn[i] != value:
			_sewn[i] = value
			is_new = true
	if is_new:
		_lay()


func _lay() -> void:
	var pieces := runs()
	for i in maxi(pieces.size(), _lines.size()):
		if i == _lines.size():
			_lines.append(_line())
		var line := _lines[i]
		line.set_deferred(&"disabled", not holds or i >= pieces.size())
		if i < pieces.size():
			(line.shape as RectangleShape2D).size.x = (pieces[i].y - pieces[i].x) * CELL
			line.position = _from + Vector2((pieces[i].x + pieces[i].y) * 0.5 * CELL, 2.0)
	changed.emit()


func _line() -> CollisionShape2D:
	var line := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size.y = 4.0
	line.shape = box
	line.one_way_collision = true
	line.one_way_collision_margin = 4.0
	line.disabled = true
	_body.add_child(line)
	return line
