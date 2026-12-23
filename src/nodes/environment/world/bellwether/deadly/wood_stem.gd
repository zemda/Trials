@tool
class_name WoodStem
extends SweepLook
## A stem of the wood. It stands in the water and shows in it, or hangs from above.

# upside down in the water, the colour of a row before him does not dim it away
const IN_WATER := Color(0.0, 10.0, 0.0)

@export var art: Texture2D
## pictures side by side
@export var kinds := 3
## px in one of them where the box has its corner, the upper left one if it stands, the lower left one if it hangs
@export var corner := Vector2(10, 16)
@export var hangs := false

var _kind := 0
var _side := 1.0
# px from the lower edge of the box down to the water
var _foot := 0.0


func _ready() -> void:
	super()
	var dice := hash(Vector2i(global_position))
	_side = 1.0 if dice & 1 else -1.0
	_kind = (dice >> 1) % kinds
	_foot = _to_water()
	_show_water()


func _sway() -> void:
	var off := _off(global_position.x)
	skew = (-off if hangs else off) / box.y
	position.x = off if hangs else 0.0
	if hangs:
		return
	if in_row != null:
		_show_water()
	if _to_water() != _foot:
		_foot = _to_water()
		queue_redraw()


# where the water of its row is in the picture
func _show_water() -> void:
	var water := WalkingHouse.water()
	if in_row != null:
		var center := DepthPlane.view_center(get_viewport()).y
		water = center + (water - center) * HousePainter.size_at(in_row.row)
		set_instance_shader_parameter(HouseFigure.DEPTH, minf(in_row.row - HouseRows.eye(), 0.0))
	set_instance_shader_parameter(HouseFigure.WATERLINE, water)


func _to_water() -> float:
	return WalkingHouse.water() - global_position.y


func _draw() -> void:
	var size := Vector2(art.get_width() / float(kinds), art.get_height())
	if not hangs:
		size.y = minf(size.y, corner.y + box.y + _foot)
		if size.y <= 0.0:
			return
	var part := Rect2(Vector2(_kind * size.x, 0.0), size)
	var place := Rect2(Vector2(-corner.x - box.x * 0.5, -corner.y if hangs else -size.y), size)
	for up in HousePainter.TURNS:
		if hangs and up < 0.0:
			continue
		draw_set_transform(Vector2(box.x * 0.5, 0.0 if hangs else _foot), 0.0, Vector2(_side, up))
		draw_texture_rect_region(art, place, part, HousePainter.BODY if up > 0.0 else IN_WATER)
