class_name CreatureFigure
extends RefCounted
## the parts of one body on the skin. they are placed once a tick, the engine blends them in between

## see creature_skin.gdshader
const BURNS := 0.94

static var _raw: CanvasItemMaterial

## the number of the body in what it draws, see creature_skin.gdshader
var band := 0
var light: CreatureLight

var _whole: RID
var _items: Array[RID] = []
var _sheet: CreatureSheet


func _init(skin: CreatureSkin, sheet: CreatureSheet) -> void:
	band = skin.next_band()
	_whole = new_item(skin.get_canvas_item())
	_sheet = sheet
	for i in sheet.names.size():
		var item := new_item(_whole)
		RenderingServer.canvas_item_set_draw_index(item, i)
		_items.append(item)
		wear(i, i)
	light = CreatureLight.new(skin, sheet, _whole, _items)


## data for the shader of the skin, no light may fall on it before
static func new_item(parent: RID) -> RID:
	if _raw == null:
		_raw = CanvasItemMaterial.new()
		_raw.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var item := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item, parent)
	RenderingServer.canvas_item_set_material(item, _raw.get_rid())
	RenderingServer.canvas_item_set_default_texture_filter(item, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	return item


## a part shows another picture of the sheet, those after the last name belong to no part
func wear(part: int, picture: int) -> void:
	var cut := _sheet.cuts[picture]
	RenderingServer.canvas_item_clear(_items[part])
	RenderingServer.canvas_item_add_texture_rect_region(_items[part], Rect2(-_sheet.pivots[picture], cut.size), _sheet.picture.get_rid(), cut,
			Color(0.5 if _sheet.far[picture] else 1.0, 1.0, (band * 32 + _sheet.orders[picture]) / 255.0))


func lay(part: int, how: Transform2D) -> void:
	RenderingServer.canvas_item_set_transform(_items[part], how)


## one more part for whoever draws it himself, it is shown and cut with the others
func add_part() -> RID:
	var item := new_item(_whole)
	RenderingServer.canvas_item_set_draw_index(item, _items.size())
	_items.append(item)
	return item


func place(part: int, at: Vector2, turn := 0.0, size := Vector2.ONE) -> void:
	RenderingServer.canvas_item_set_transform(_items[part], Transform2D(turn, size, 0.0, at))


## a part that was drawn along x, length long, now goes from one point to the other
func span(part: int, from: Vector2, to: Vector2, length: float) -> void:
	var along := (to - from) / length
	lay(part, Transform2D(along, along.orthogonal() * (-1.0 / maxf(along.length(), 0.01)), from))


## three parts from the first on: upper bone, lower bone and foot
func leg(first: int, hip: Vector2, foot: Vector2, bones: Vector2, bend: Vector2, toe: Transform2D) -> void:
	var joint := TwoBone.joint(hip, foot, bones.x, bones.y, bend)
	span(first, hip, joint, bones.x)
	span(first + 1, joint, foot, bones.y)
	toe.origin = foot
	lay(first + 2, toe)


## 1 it is found at once in every map, 0 its flesh hides in the dark
func stand_out(share: float) -> void:
	RenderingServer.canvas_item_set_modulate(_whole, Color(lerpf(0.96, 1.0, share), 1.0, 1.0))
	light.shine(share)


## drawn like what is far away, for a dead one
func fade(on: bool) -> void:
	RenderingServer.canvas_item_set_modulate(_whole, Color(0.5, 1.0, 1.0) if on else Color.WHITE)
	light.shine(0.0 if on else 1.0)


## all of it red, a warning. only bone and flesh with a light of its own can do that
func burn(on: bool) -> void:
	RenderingServer.canvas_item_set_modulate(_whole, Color(BURNS, 1.0, 1.0) if on else Color.WHITE)
	if on:
		light.flare()


## all of it larger round a point, only to the eye
func swell(size: float, around: Vector2) -> void:
	RenderingServer.canvas_item_set_transform(_whole, Transform2D(0.0, Vector2(size, size), 0.0, around * (1.0 - size)))


func show_part(part: int, on: bool) -> void:
	RenderingServer.canvas_item_set_visible(_items[part], on)


func show(on: bool) -> void:
	RenderingServer.canvas_item_set_visible(_whole, on)


## it stands somewhere else at once, nothing is blended from where it was
func cut() -> void:
	RenderingServer.canvas_item_reset_physics_interpolation(_whole)
	light.cut()
	for part in _items.size():
		cut_part(part)


func cut_part(part: int) -> void:
	RenderingServer.canvas_item_reset_physics_interpolation(_items[part])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for item in _items:
			RenderingServer.free_rid(item)
		RenderingServer.free_rid(_whole)
