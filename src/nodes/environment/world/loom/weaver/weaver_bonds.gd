class_name WeaverBonds
extends Node2D
## His threads round her, and in the air the piece of the new one that already lies on her.

@export var weaver: Weaver
## px, half of what they go round
@export var girth := Vector2(56.0, 46.0)
@export var catching := Color(1.0, 1.0, 1.0)
## seconds a thread takes from the timber to her
@export var pulls := 0.16

## where each goes into her and comes out again
var _ends := PackedVector2Array()
var _from := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var _age := 1.0
var _felt := PackedVector2Array()
var _is_felt := false
var _is_caught := false
var _ropes: Array[Line2D] = []


func _ready() -> void:
	_ropes.assign(get_children())
	_felt.resize(8)


func put(knots: PackedVector2Array) -> void:
	_ends.clear()
	_age = 1.0
	for rope in _ropes:
		rope.visible = false
	for i in range(0, knots.size(), 2):
		_wind(knots[i], knots[i + 1])


func tie(from: Vector2, to: Vector2) -> void:
	_wind(from, to)
	_from[0] = from
	_from[1] = to
	_age = 0.0


## his newest thread, or null. It lies on her while it is in the air and would hold
func feel(line: ThreadLine) -> void:
	var lies := line != null and line.way == ThreadLine.Way.LOOSE and line.holds
	var piece := weaver.piece_in(line.left, line.right) if lies else Vector2.ZERO
	if piece.y <= piece.x:
		if _is_felt:
			_is_felt = false
			_is_caught = false
			queue_redraw()
		return
	_is_felt = true
	for i in _felt.size():
		_felt[i] = to_local(line.point_at(lerpf(piece.x, piece.y, i / float(_felt.size() - 1))))
	if not _is_caught and _felt[0].distance_to(_felt[-1]) > 64.0:
		_is_caught = true
		weaver.shudder(30.0)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _age < 1.0:
		_age = minf(_age + delta / pulls, 1.0)
		_lay((_ends.size() >> 1) - 1, _age * _age)


func _draw() -> void:
	if _is_felt:
		draw_polyline(_felt, catching, 4.0 if _is_caught else 2.0)


## where it lay when it caught her does not matter, it is wound over her middle
func _wind(from: Vector2, to: Vector2) -> void:
	var way := (to - from).normalized()
	var reach := 1.0 / (way / girth).length()
	var aside := way.orthogonal() * (_ends.size() * 5.0 - 12.0)
	_ends.append(aside - way * reach)
	_ends.append(aside + way * reach)
	_lay((_ends.size() >> 1) - 1, 1.0)


func _lay(index: int, pulled: float) -> void:
	var rope := _ropes[index]
	var a := to_local(_from[0]).lerp(_ends[index * 2], pulled) if pulled < 1.0 else _ends[index * 2]
	var b := to_local(_from[1]).lerp(_ends[index * 2 + 1], pulled) if pulled < 1.0 else _ends[index * 2 + 1]
	var bulge := (b - a).orthogonal() * 0.09 * pulled * (1.0 if index % 2 == 0 else -1.0)
	rope.visible = true
	for k in rope.get_point_count():
		var at := k / float(rope.get_point_count() - 1)
		rope.set_point_position(k, a.lerp(b, at) + bulge * sin(at * PI))
