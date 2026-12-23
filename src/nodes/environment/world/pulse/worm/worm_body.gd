class_name WormBody
extends Node2D
## all of a worm behind its head in one mesh that never changes, worm_body.gdshader lays it along the line

enum Piece { PLATE, SEGMENT, SHADE, THIGH, SHIN, TAIL, STUMP }

const PLATE := 16.0
## how many corners of a line the shader takes
const CORNERS := 16
## px round the line that he may fill
const FILLS := 80.0
## the head lies over the last plates (px)
const NECK := 36.0
## s until a bitten end has drawn itself together
const CLOSES := 0.35
## s after which a beat is out of him
const PASSED := 4.0
## nothing above moves, there he is stood on (px over the road)
const FIRM := 40.0
## px behind his end, from the first plate of the tail to the last
const TAIL: PackedByteArray = [9, 22, 34, 45, 54]
const WHIPS := 58
const QUAD: PackedVector2Array = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]

@export var sheet: CreatureSheet
## what grows on him from the tail on, the next worm begins somewhere else
@export var wears := PackedByteArray()

var _points := PackedVector2Array()
var _from := PackedVector2Array()
var _what := PackedColorArray()
var _order := PackedInt32Array()
var _plates := 0
var _was := 0.0
var _front := 0.0
var _drawn := INF
var _age := INF
var _stepped_on := -1
var _closed := 0.0

@onready var _look: ShaderMaterial = material
@onready var _heart := Heartbeat.of(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(is_visible_in_tree())


func _process(_delta: float) -> void:
	var share := 1.0
	if get_tree().physics_interpolation and _stepped_on == Engine.get_physics_frames():
		share = Engine.get_physics_interpolation_fraction()
	var now := lerpf(_was, _front, share)
	if now != _drawn:
		_drawn = now
		_look.set_shader_parameter(&"front", now)
	var age := minf(_heart.age, PASSED) if _heart != null else PASSED
	if age != _age:
		_age = age
		_look.set_shader_parameter(&"age", age)


func _draw() -> void:
	if _plates > 0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _order, _points, _what, _from, PackedInt32Array(), PackedFloat32Array(), sheet.picture.get_rid())


func lay(line: WormLine, front: float, length: float) -> void:
	assert(line.corners.size() <= CORNERS)
	var corners := PackedVector3Array()
	var room := Rect2(line.corners[0], Vector2.ZERO)
	var far := 0.0
	for i in line.corners.size():
		var corner := line.corners[i]
		far += corner.distance_to(line.corners[maxi(i - 1, 0)])
		corners.append(Vector3(corner.x, corner.y, far))
		room = room.expand(corner)
	corners.resize(CORNERS)
	_look.set_shader_parameter(&"corners", corners)
	_look.set_shader_parameter(&"count", line.corners.size())
	_look.set_shader_parameter(&"whole", length)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, room.grow(FILLS))
	_was = front
	_front = front
	_closed = 0.0
	if _plates < roundi(length / PLATE):
		_plates = roundi(length / PLATE)
		_build()


## once a tick. grown is how much of a head he has, is_cut that a ring took his tail
func follow(front: float, length: float, grown: float, is_cut: bool, shake: Vector2) -> void:
	_was = _front if _stepped_on >= 0 else front
	_front = front
	_stepped_on = Engine.get_physics_frames()
	_closed = minf(_closed + get_physics_process_delta_time() / CLOSES, 1.0) if is_cut else 0.0
	var rest := 1.0 - grown
	_look.set_shader_parameter(&"size", length)
	_look.set_shader_parameter(&"neck", NECK * floorf(grown))
	_look.set_shader_parameter(&"shake", shake)
	_look.set_shader_parameter(&"ends", Vector4(0.0, _closed, rest, 0.0) if is_cut else Vector4(1.0, 0.0, 0.0, ceilf(rest)))


## what is drawn first lies behind
func _build() -> void:
	_points.clear()
	_from.clear()
	_what.clear()
	_order.clear()
	var first := owner.get_index() * 5
	for i in _plates:
		_add(Piece.THIGH, i, &"thigh", false)
		_add(Piece.SHIN, i, &"shin", false)
	for i in _plates:
		_add(Piece.SHADE, i, &"shade")
	for i in _plates:
		_add(Piece.SEGMENT, i, &"segment_%d" % (i % 2))
	for i in _plates:
		_add(Piece.THIGH, i, &"thigh")
		_add(Piece.SHIN, i, &"shin")
	for near: bool in [false, true]:
		_add(Piece.TAIL, WHIPS, &"whips", near)
		for i in range(TAIL.size() - 1, -1, -1):
			_add(Piece.TAIL, TAIL[i], &"tail_%d" % i, near)
		_add(Piece.STUMP, 0, &"stump", near)
	for i in _plates:
		_add(Piece.PLATE, i, &"plate_%d" % wears[(first + i) % wears.size()])
	queue_redraw()


func _add(piece: Piece, number: int, named: String, near := true) -> void:
	var place := sheet.names.find(named)
	var cut := sheet.cuts[place]
	var pivot := sheet.pivots[place]
	var what := Color(piece / 255.0, number / 255.0, 1.0 if near else 0.0)
	var firm := clampf(pivot.y - FIRM, 0.0, cut.size.y)
	if piece == Piece.PLATE or piece == Piece.SEGMENT:
		_quad(Rect2(0.0, 0.0, cut.size.x, firm), cut, pivot, what)
		_quad(Rect2(0.0, firm, cut.size.x, cut.size.y - firm), cut, pivot, what)
	else:
		_quad(Rect2(Vector2.ZERO, cut.size), cut, pivot, what)


func _quad(part: Rect2, cut: Rect2, pivot: Vector2, what: Color) -> void:
	var first := _points.size()
	for corner in QUAD:
		var at := part.position + corner * part.size
		_points.append(at - pivot)
		_from.append((cut.position + at) / sheet.picture.get_size())
		_what.append(what)
	for k: int in [0, 1, 2, 0, 2, 3]:
		_order.append(first + k)
