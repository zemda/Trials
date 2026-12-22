class_name Crumbs
extends RefCounted
## loose bits of the ground that fall from a body or fly from under its feet, and dust in the air

const MOST := 40
const WEIGHT := 620.0
const IN_FRONT := 1000

var _items: Array[RID] = []
var _at := PackedVector2Array()
var _rate := PackedVector2Array()
var _left := PackedFloat32Array()
var _heavy := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _next := 0
var _flying := 0


func _init(skin: CreatureSkin) -> void:
	for i in MOST:
		var item := CreatureFigure.new_item(skin.get_canvas_item())
		RenderingServer.canvas_item_set_draw_index(item, IN_FRONT)
		RenderingServer.canvas_item_set_visible(item, false)
		# the code of a crumb in creature_skin.gdshader
		RenderingServer.canvas_item_add_rect(item, Rect2(-0.5, -0.5, 1.0 + i % 2, 1.0), Color(130.0 / 255.0, 0.5, 1.0))
		_items.append(item)
	_at.resize(MOST)
	_rate.resize(MOST)
	_left.resize(MOST)
	_heavy.resize(MOST)
	_floor.resize(MOST)


func drop(at: Vector2, rate: Vector2, life: float, floor_y: float, heavy := 1.0) -> void:
	if _left[_next] <= 0.0:
		_flying += 1
	_at[_next] = at
	_rate[_next] = rate
	_left[_next] = life
	_heavy[_next] = heavy * WEIGHT
	_floor[_next] = floor_y - 0.5
	RenderingServer.canvas_item_set_transform(_items[_next], Transform2D(0.0, at))
	RenderingServer.canvas_item_reset_physics_interpolation(_items[_next])
	RenderingServer.canvas_item_set_visible(_items[_next], true)
	_next = (_next + 1) % MOST


func are_flying() -> bool:
	return _flying > 0


func step(delta: float) -> void:
	for i in MOST:
		if _left[i] <= 0.0:
			continue
		_left[i] -= delta
		if _left[i] <= 0.0:
			_flying -= 1
			RenderingServer.canvas_item_set_visible(_items[i], false)
			continue
		var rate := _rate[i] + Vector2(0.0, _heavy[i] * delta)
		var at := _at[i] + rate * delta
		if at.y > _floor[i]:
			at.y = _floor[i]
			rate = Vector2(rate.x * 0.4, rate.y * -0.2)
		_at[i] = at
		_rate[i] = rate
		RenderingServer.canvas_item_set_transform(_items[i], Transform2D(0.0, at))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for item in _items:
			RenderingServer.free_rid(item)
