class_name WaterProp
extends WaterPlane

# a light down there shines that much more, the water takes it again
const UNDER_WATER := 1.3
const DROWNED := HousePainter.MIRRORED * 2.0

@export var art: Texture2D
## drawn over it, shines through the fog
@export var lights: Texture2D
## px of the picture under water
@export var sunk := 14.0
## px after which each comes again when the land goes by, 0 never
@export var period := 0.0
## off for what stands on land
@export var mirrored := true
## seen through when he is in the row behind it
@export var clears_view := false
## from and to which x they stand, asked each time one comes round, everywhere without one
@export var stretches: Array[Vector2] = []
## what is under water is seen through it, instead of its picture upside down
@export var drowned := false
## its lights flare when a bell rings
@export var answers := false
## degrees to each side, it hangs from its upper edge
@export var swings := 0.0
@export var swing_time := 6.0

var _turns := PackedFloat32Array()
var _stands: Array[bool] = []
var _asked := false
var _flares := PackedFloat32Array()
var _swung := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_turns.resize(get_child_count())
	_stands.resize(get_child_count())
	_stands.fill(stretches.is_empty())
	_flares.resize(get_child_count())
	set_physics_process(false)
	set_process(swings > 0.0)
	if answers:
		add_to_group(BellWave.HEARERS)
	super()


func _in_the_fog() -> float:
	return super() if clears_view else maxf(super(), 0.0)


func _process(delta: float) -> void:
	_swung = fposmod(_swung + delta / swing_time, 1.0)
	queue_redraw()


func _follow_view() -> void:
	super()
	if period > 0.0 and _comes_round():
		queue_redraw()


func _comes_round() -> bool:
	var changed := false
	for i in _turns.size():
		var x := (get_child(i) as Node2D).position.x
		var turn := _turn(x, period)
		if turn == _turns[i] and _asked:
			continue
		changed = true
		_turns[i] = turn
		x += turn - gone
		_stands[i] = stretches.is_empty() or stretches.any(func(s: Vector2) -> bool: return x > s.x and x < s.y)
	_asked = true
	return changed


func ring_passes(from: Vector2, was: float, now: float, _what: BellWave.Call) -> bool:
	for i in _flares.size():
		var spot := (get_child(i) as Node2D).position.x + _turns[i] - gone
		if BellWave.passes(from, was, now, Vector2(spot, row)):
			_flares[i] = 1.0
			set_physics_process(true)
	return false


func _physics_process(delta: float) -> void:
	var most := 0.0
	for i in _flares.size():
		_flares[i] *= exp(-WalkingHouse.CALM * delta)
		most = maxf(most, _flares[i])
	set_physics_process(most > 0.01)
	queue_redraw()


func _draw() -> void:
	var size := art.get_size()
	var part := Rect2(0.0, 0.0, size.x, maxf(size.y - sunk, 0.0))
	for i in get_child_count():
		if not _stands[i]:
			continue
		var spot: Marker2D = get_child(i)
		if drowned:
			_draw_drowned(spot, i)
		for up in HousePainter.TURNS:
			if up < 0.0 and not mirrored:
				continue
			draw_set_transform(Vector2(spot.position.x + _turns[i], water), 0.0, spot.scale * Vector2(1.0, up))
			if swings > 0.0:
				_hang(spot, i, part.size.y)
			var place := Rect2(Vector2(-size.x * 0.5, -part.size.y), part.size)
			draw_texture_rect_region(art, place, part, HousePainter.BODY if up > 0.0 else HousePainter.MIRRORED)
			if lights != null:
				draw_texture_rect_region(lights, place, part, _shine(1.0 + _flares[i], HousePainter.BODY if up > 0.0 else HousePainter.MIRRORED))


func _draw_drowned(spot: Marker2D, i: int) -> void:
	var size := art.get_size()
	var part := Rect2(0.0, maxf(size.y - sunk, 0.0), size.x, minf(sunk, size.y))
	var place := Rect2(Vector2(-size.x * 0.5, sunk - part.size.y), part.size)
	draw_set_transform(Vector2(spot.position.x + _turns[i], water), 0.0, spot.scale)
	draw_texture_rect_region(art, place, part, DROWNED)
	if lights != null:
		draw_texture_rect_region(lights, place, part, _shine(UNDER_WATER + _flares[i], DROWNED))


func _hang(spot: Marker2D, i: int, high: float) -> void:
	var held := Vector2(0.0, -high * spot.scale.y)
	var turned := deg_to_rad(swings) * sin(TAU * _swung + i)
	draw_set_transform(Vector2(spot.position.x + _turns[i], water) + held - held.rotated(turned), turned, spot.scale)


func _shine(much: float, tone: Color) -> Color:
	return Color(HousePainter.LIGHTS * much + tone, 1.0)
