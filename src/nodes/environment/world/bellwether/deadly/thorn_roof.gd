@tool
class_name ThornRoof
extends SweepLook
## A hanging thicket as wide as its box. With a land it runs by inside, only its two ends stay.

# px from one growth to the next, and how far each stands off that
const STEP := 178.0
const STRAYS := 28
# px of the box that only its ends fill
const ENDS_ONLY := 12.0
# over both its ends, far from him, it goes on into the wood
const BEYOND := Color(0.3, 0.36, 0.38)
const BEYOND_UP := -112.0
const BEYOND_LEANS := 2.5
# s from one picture to the next while only the wind is in it
const LAZY := 0.025

@export var art: Texture2D
@export var growths := 4
## where it begins and where it is over, side by side
@export var ends: Texture2D
## px that these stand out of the box
@export var ends_out := 12.0
## what it runs by with
@export var land: SlidingLand

# px its far end came nearer in the last tick
var _comes := 0.0
var _drawn := 0.0


func fit(to: Vector2, hangs_on: float) -> void:
	_comes = maxf(box.x - to.x, 0.0)
	super(to, hangs_on)


func _sway() -> void:
	if land == null and _shaken < 0.02 and _clock - _drawn < LAZY:
		return
	_drawn = _clock
	queue_redraw()


func _covers() -> Rect2:
	return Rect2(0.0, -box.y, box.x, box.y).grow(ends_out)


func _draw() -> void:
	if box.x <= 0.0:
		return
	var behind := 1.0 - Engine.get_physics_interpolation_fraction()
	var gone := land.gone - land.speed * behind / Engine.physics_ticks_per_second if land != null else 0.0
	var wide := box.x + _comes * behind
	if wide > STEP:
		_beyond(1, 0.0)
		_beyond(2, wide)
	_between(gone, wide)
	_end(0, wide)
	_end(1, wide)


func _between(gone: float, wide: float) -> void:
	var size := Vector2(art.get_width() / float(growths), art.get_height())
	for i in range(floori((gone - size.x - STRAYS) / STEP), ceili((gone + wide) / STEP)):
		var dice := hash(Vector2i(i, 0))
		var x := i * STEP + dice % STRAYS - gone
		var from := maxf(ENDS_ONLY - x, 0.0)
		var seen := minf(wide - ENDS_ONLY - x, size.x) - from
		if seen <= 0.0:
			continue
		var side := 1.0 if dice & 64 else -1.0
		var part := Rect2((dice >> 8) % growths * size.x + (from if side > 0.0 else size.x - from - seen), 0.0, seen, size.y)
		_hang(art, part, x + from + seen * 0.5, side, 0.0, 1.0, Color.WHITE)


func _beyond(which: int, x: float) -> void:
	var size := Vector2(art.get_width() / float(growths), art.get_height())
	_hang(art, Rect2(Vector2(which * size.x, 0.0), size), x, 1.0, BEYOND_UP, BEYOND_LEANS, BEYOND)


func _end(which: int, wide: float) -> void:
	var size := Vector2(ends.get_width() * 0.5, ends.get_height())
	# a narrow one is shared by both
	var seen := minf(size.x, ends_out + wide * 0.5 + 8.0)
	var part := Rect2(0.0 if which == 0 else ends.get_width() - seen, 0.0, seen, size.y)
	_hang(ends, part, seen * 0.5 - ends_out if which == 0 else wide + ends_out - seen * 0.5, 1.0, 0.0, 0.5, Color.WHITE)


func _hang(from: Texture2D, part: Rect2, x: float, side: float, lift: float, leans: float, tint: Color) -> void:
	var off := _off(global_position.x + x) * leans
	draw_set_transform_matrix(Transform2D(Vector2(side, 0.0), Vector2(off / part.size.y, 1.0), Vector2(x + off, lift)))
	draw_texture_rect_region(from, Rect2(Vector2(-part.size.x * 0.5, -part.size.y), part.size), part, tint)
