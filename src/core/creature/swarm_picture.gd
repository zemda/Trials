class_name SwarmPicture
extends RefCounted
## all bodies of a swarm in one mesh that never changes, creature_swarm.gdshader puts each where it is

const SHADER := preload("res://assets/shaders/creature_swarm.gdshader")
const CORNERS: PackedVector2Array = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
const BODY := 1.0
const EYE := 0.5

var _item: RID
var _look := ShaderMaterial.new()
var _points := PackedVector2Array()
var _from := PackedVector2Array()
var _what := PackedColorArray()
var _order := PackedInt32Array()


func _init(figure: CreatureFigure, sheet: SwarmSheet) -> void:
	_look.shader = SHADER
	_look.set_shader_parameter(&"stride", float(sheet.stride) / sheet.picture.get_width())
	_item = figure.add_part()
	RenderingServer.canvas_item_set_material(_item, _look.get_rid())
	for i in sheet.sizes.size():
		var cut := sheet.cuts[sheet.sizes[i]]
		var pivot := sheet.pivots[sheet.sizes[i]]
		var kind := sheet.kinds[i]
		var place := (figure.band * 32 + sheet.orders[i]) / 255.0
		_add(Rect2(-pivot, cut.size), Rect2(cut.position / sheet.picture.get_size(), cut.size / sheet.picture.get_size()), Color(kind / 255.0, i / 255.0, place, BODY))
		if kind & SwarmSheet.Kind.BURNS:
			_add(Rect2(-1.0, -1.0, 2.0, 2.0), Rect2(pivot, Vector2.ZERO), Color(kind / 255.0, i / 255.0, place, EYE))
	RenderingServer.canvas_item_add_triangle_array(_item, _order, _points, _what, _from, PackedInt32Array(), PackedFloat32Array(), sheet.picture.get_rid())


## once a tick. core is where it kills, middle, moved and closed tell of the mass, head where it turns to, ran how far light has run over it, room what they may fill
func lay(swarm: Swarm, core: Vector2, middle: Vector2, moved: Vector2, closed: float, head: Vector2, beat: float, ran: float, room: Rect2) -> void:
	_look.set_shader_parameter(&"core", core)
	_look.set_shader_parameter(&"closed", closed)
	_look.set_shader_parameter(&"was", swarm.was)
	_look.set_shader_parameter(&"at", swarm.at)
	_look.set_shader_parameter(&"middle", middle)
	_look.set_shader_parameter(&"moved", moved)
	_look.set_shader_parameter(&"head", head)
	_look.set_shader_parameter(&"beat", beat)
	_look.set_shader_parameter(&"ran", ran)
	RenderingServer.canvas_item_set_custom_rect(_item, true, room)


## up from what each sits on, twice as long when it opens its wings, nothing for those that fly
func seat(up: PackedVector2Array) -> void:
	_look.set_shader_parameter(&"up", up)


## once a frame. the engine cannot blend by itself what happens inside a mesh
func blend(share: float) -> void:
	_look.set_shader_parameter(&"between", share)


func _add(where: Rect2, from: Rect2, what: Color) -> void:
	var first := _points.size()
	for corner in CORNERS:
		_points.append(where.position + corner * where.size)
		_from.append(from.position + corner * from.size)
		_what.append(what)
	for k: int in [0, 1, 2, 0, 2, 3]:
		_order.append(first + k)
