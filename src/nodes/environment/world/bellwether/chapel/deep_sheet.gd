class_name DeepSheet
extends RefCounted
## a floor or a wall that goes away from us, in small squares, or its courses wave

# how many away from us, how many from foot to head
const NET := Vector2i(8, 4)

static var _order := _corners()

var _from := PackedVector2Array()
var _points := PackedVector2Array()


## how much of its picture lies away from us, how much from foot to head
func _init(deep: Vector2, high: Vector2) -> void:
	for away in NET.x + 1:
		for up in NET.y + 1:
			_from.append(deep * away / NET.x + high * up / NET.y)
	_points.resize(_from.size())


## foot and head as they are in the play plane
func draw(canvas: CanvasItem, art: Texture2D, foot: Vector2, head: Vector2, center: Vector2, deep: float, tone: Color) -> void:
	var i := 0
	for away in NET.x + 1:
		var size := HousePainter.size_at(deep * away / NET.x)
		var at := center + (foot - center) * size
		var step := (head - foot) * (size / NET.y)
		for up in NET.y + 1:
			_points[i] = at + step * up
			i += 1
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _order, _points, PackedColorArray([tone]), _from, PackedInt32Array(), PackedFloat32Array(), art.get_rid())


static func _corners() -> PackedInt32Array:
	var order := PackedInt32Array()
	for away in NET.x:
		for up in NET.y:
			var i := away * (NET.y + 1) + up
			var beyond := i + NET.y + 1
			order.append_array([i, i + 1, beyond, i + 1, beyond + 1, beyond])
	return order
