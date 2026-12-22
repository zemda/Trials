class_name VeinWay
extends Line2D
## one drawing of the vein along a way of his, the knots lie evenly on it from its first point on
## 55 tiles long and the light runs as fast as he does

signal lit(at: Vector2)
signal went_out(at: Vector2)
signal thudded_again(at: Vector2)

const FLASH := 0.45
const BEATS := Color(1.0, 0.95, 0.86)
const WRITES := Color(1.0, 0.72, 0.34)
## parts of the halo, a thud opens, a knot he writes closes
const WIDE := 1.15
const CLOSE := 0.3
const MARGIN := 64.0
const LIGHT := &"light"
const LOOP := &"loop"

## s after each thud at which it comes up once more, a whole number of knots, 0 for never
@export var echo := 0.0
## the knot on its first point, where the light comes in and starts over after a death
@export var begins := 0

var _places := PackedVector2Array()
var _length := 0.0
var _thick := {}
var _flash := INF
var _closes := false
## knots at which a thud is still to come up again
var _due := PackedByteArray()
## where one came up last, his answer may come a knot late
var _came_up := -1

@onready var _vein := Vein.of(self)
@onready var _skin := material as ShaderMaterial
@onready var _knots: VeinKnots = $Knots
@onready var _halo: Sprite2D = $Flash
@onready var _embers: CPUParticles2D = $Embers
@onready var _light: Node2D = $Light
@onready var _seen: VisibleOnScreenNotifier2D = $Seen


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	_vein.join(self)
	_vein.moved.connect(_on_moved)
	_vein.beat.connect(_on_beat)
	_vein.wrote.connect(_on_wrote)
	_seen.rect = (global_transform.affine_inverse() * bounds()).grow(MARGIN)
	_seen.screen_entered.connect(_wake)
	_seen.screen_exited.connect(set_physics_process.bind(false))
	set_physics_process(false)
	set_process(false)
	_along(0.0)
	_skin.set_shader_parameter(LOOP, _length if points[0].is_equal_approx(points[-1]) else 0.0)


func thicken(knot: int) -> void:
	_thick[knot] = true


func is_thick(knot: int) -> bool:
	return _thick.has(knot) or knot in _due or knot == _came_up


## where the knot is, in its own space
func place(knot: int) -> Vector2:
	if _places.is_empty():
		for i in Vein.of(self).knots:
			_places.append(_along(_since_begin(i)))
	return _places[knot]


func bounds() -> Rect2:
	var box := Rect2(to_global(points[0]), Vector2.ZERO)
	for point in points:
		box = box.expand(to_global(point))
	return box


func distance_to(world: Vector2) -> float:
	var at := to_local(world)
	var least := INF
	for i in points.size() - 1:
		least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, points[i], points[i + 1])))
	return least


func _since_begin(phase: float) -> float:
	return fposmod(phase - begins, Vein.of(self).knots)


func _along(phase: float) -> Vector2:
	if _length == 0.0:
		for i in points.size() - 1:
			_length += points[i].distance_to(points[i + 1])
	var left := _length * phase / Vein.of(self).knots
	for i in points.size() - 1:
		var leg := points[i].distance_to(points[i + 1])
		if left <= leg:
			return points[i].move_toward(points[i + 1], left)
		left -= leg
	return points[-1]


func reset() -> void:
	_due.clear()
	_came_up = -1
	_flash = INF
	_halo.hide()
	_wake()


func _wake() -> void:
	set_physics_process(_seen.is_on_screen())
	_carry_light()
	_light.reset_physics_interpolation()
	_knots.refresh()


func _carry_light() -> void:
	var phase := _since_begin(_vein.phase())
	_light.position = _along(phase)
	_skin.set_shader_parameter(LIGHT, _length * phase / _vein.knots)


func _physics_process(_delta: float) -> void:
	_carry_light()
	if _since_begin(_vein.phase()) == 0.0:
		_light.reset_physics_interpolation()


func _on_moved() -> void:
	var due := _due.find(_vein.light)
	if due >= 0:
		_due.remove_at(due)
		_came_up = _vein.light
		_show_flash(_vein.light, WRITES)
		thudded_again.emit(to_global(place(_vein.light)))
	elif _came_up != posmod(_vein.light - 1, _vein.knots):
		_came_up = -1
	if _seen.is_on_screen():
		_knots.refresh()


func _on_beat() -> void:
	_show_flash(_vein.light, BEATS)
	if echo > 0.0:
		_due.append(posmod(_vein.light + roundi(echo / _vein.knot_time), _vein.knots))


func _on_wrote(knot: int) -> void:
	_show_flash(knot, WRITES, true)
	lit.emit(to_global(place(knot)))
	if _vein.lost >= 0:
		_embers.position = place(_vein.lost)
		_embers.restart()
		went_out.emit(to_global(_embers.position))


func _show_flash(knot: int, color: Color, closes := false) -> void:
	_flash = 0.0
	_closes = closes
	_halo.position = place(knot)
	_halo.modulate = color
	_halo.show()
	_process(0.0)
	set_process(true)


func _process(delta: float) -> void:
	_flash = minf(_flash + delta, FLASH)
	var gone := _flash / FLASH
	var open := 1.0 - (1.0 - gone) * (1.0 - gone)
	_halo.scale = Vector2.ONE * lerpf(CLOSE, WIDE, 1.0 - open if _closes else open)
	_halo.modulate.a = sin(PI * gone) if _closes else 1.0 - gone
	if gone >= 1.0:
		_halo.hide()
		set_process(false)
