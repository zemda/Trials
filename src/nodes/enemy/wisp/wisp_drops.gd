class_name WispDrops
extends RefCounted
## the last water. what is not in the bell hangs in the air as if the hall were still full, until the bell drinks it

const COUNT := 12
## share of its speed a drop keeps in a tick
const KEEPS := 0.88
## how fast one that hangs goes down, and one that runs down a wall (px/s)
const SINKS := 5.0
const RUNS := Vector2(12.0, 52.0)
## how fast the bell draws them, and how much of that they take on in a tick
const DRAWN := 260.0
const TURNS := 0.22
## this near it is in (px)
const IN := 5.0
const BEHIND := -1
## its pictures come after those of the water in the bell, large to small
const PICTURES := WispBody.WATERS + COUNT + 1
const SIZES := 3
## slower than this it hangs with its tip up (px/s)
const HANGS := 30.0

## how many are not in the bell
var out := 0

var _dice: RandomNumberGenerator
var _items: Array[RID] = []
var _is_out := PackedByteArray()
var _at := PackedVector2Array()
var _rate := PackedVector2Array()
var _falls := PackedFloat32Array()


func _init(skin: CreatureSkin, sheet: CreatureSheet, dice: RandomNumberGenerator) -> void:
	_dice = dice
	for i in COUNT:
		var item := CreatureFigure.new_item(skin.get_canvas_item())
		RenderingServer.canvas_item_set_draw_index(item, BEHIND)
		RenderingServer.canvas_item_set_visible(item, false)
		var picture := PICTURES + i % SIZES
		var cut := sheet.cuts[picture]
		RenderingServer.canvas_item_add_texture_rect_region(item, Rect2(-sheet.pivots[picture], cut.size), sheet.picture.get_rid(), cut)
		_items.append(item)
	_is_out.resize(COUNT)
	_at.resize(COUNT)
	_rate.resize(COUNT)
	_falls.resize(COUNT)


func all_in() -> void:
	out = 0
	_is_out.fill(0)
	for item in _items:
		RenderingServer.canvas_item_set_visible(item, false)


## one is torn off by its speed
func lose(at: Vector2, line: Vector2) -> void:
	_let_out(at, line * _dice.randf_range(20.0, 90.0) + line.orthogonal() * _dice.randf_range(-64.0, 64.0), SINKS)


## it stopped, all that is left goes on
func spill(at: Vector2, line: Vector2) -> void:
	for i in COUNT - out:
		_let_out(at, line * _dice.randf_range(120.0, 330.0) + line.orthogonal() * _dice.randf_range(-110.0, 110.0), SINKS)


## all that is left bursts on a wall and runs down
func burst(at: Vector2, off: Vector2) -> void:
	for i in COUNT - out:
		_let_out(at + off * _dice.randf_range(0.5, 2.5), off.orthogonal() * _dice.randf_range(-190.0, 190.0) + off * _dice.randf_range(-20.0, 40.0),
				_dice.randf_range(RUNS.x, RUNS.y))


## what is nearer than reach is drawn to the mouth. how many got there
func step(mouth: Vector2, room: WispRoom, reach: float, delta: float) -> int:
	var drunk := 0
	for i in COUNT:
		if _is_out[i] == 0:
			continue
		var off := mouth - _at[i]
		var far := off.length()
		if far < IN and reach > 0.0:
			_is_out[i] = 0
			drunk += 1
			RenderingServer.canvas_item_set_visible(_items[i], false)
			continue
		if far < reach:
			_rate[i] = _rate[i].lerp(off * (DRAWN / far), TURNS)
		else:
			_rate[i] = Vector2(_rate[i].x * KEEPS, lerpf(_falls[i], _rate[i].y, KEEPS))
		_at[i] = (_at[i] + _rate[i] * delta).clamp(room.low, room.high)
		_lay(i)
	out -= drunk
	return drunk


func _let_out(at: Vector2, rate: Vector2, falls: float) -> void:
	var i := _is_out.find(0)
	if i < 0:
		return
	out += 1
	_is_out[i] = 1
	_at[i] = at
	_rate[i] = rate
	_falls[i] = falls
	_lay(i)
	RenderingServer.canvas_item_reset_physics_interpolation(_items[i])
	RenderingServer.canvas_item_set_visible(_items[i], true)


## its tip points where it comes from
func _lay(i: int) -> void:
	var turn := snappedf((_rate[i] + Vector2(0.0, HANGS)).angle(), PI * 0.5) - PI * 0.5
	RenderingServer.canvas_item_set_transform(_items[i], Transform2D(turn, _at[i].floor()))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for item in _items:
			RenderingServer.free_rid(item)
