class_name BellWave
extends Node2D

# they have ring_passes(from, was, now, call), true and they hear no more of this ring
const HEARERS := &"hears_bells"
const SPEED := 820.0
const FADES := 1700.0
const COLOR := Color(0.8, 0.88, 0.85)
const WIDTH := 2.0
const RINGS: Array[float] = [0.0, 46.0, 104.0]
const BLOW := 54.0
const BLOW_TIME := 0.32
const BLOW_CORNERS := 24

## how bright its rings are, and how much of them the water swallows, over 1 they have gaps
@export_range(0.0, 1.0, 0.05) var shine := 1.0
@export_range(0.0, 3.0, 0.05) var broken := WaterRing.BROKEN


class Call:
	var reach := 0.0
	# NAN leaves them in their row
	var row := NAN
	var emblem: Emblem
	# x from, to of who it calls, all in reach when zero
	var span := Vector2.ZERO
	# px beside the bell they go to
	var beside := 0.0


var radius := 0.0
# px behind the play plane
var row := 0.0

var _call := Call.new()
var _hearers: Array[Node] = []
var _from := Vector2.ZERO
var _water := 0.0
var _line := PackedVector2Array()
var _light := PackedColorArray()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(LevelManager.RESETS)
	reset()


func reset() -> void:
	set_physics_process(false)
	hide()


func ring(reach: float, deep: bool, emblem: Emblem = null, span := Vector2.ZERO, beside := 0.0) -> void:
	radius = 0.0
	_call.reach = reach
	_call.row = 0.0 if deep else NAN
	_call.emblem = emblem
	_call.span = span
	_call.beside = beside
	_from = global_position
	_water = WalkingHouse.water()
	_hearers = get_tree().get_nodes_in_group(HEARERS)
	set_physics_process(true)
	show()


func _physics_process(delta: float) -> void:
	var was := radius
	radius += SPEED * delta
	for i in range(_hearers.size() - 1, -1, -1):
		if _hearers[i].ring_passes(_from, was, radius, _call):
			_hearers.remove_at(i)
	queue_redraw()
	if radius > maxf(FADES, _call.reach):
		reset()


static func passes(from: Vector2, was: float, now: float, place: Vector2) -> bool:
	var far := Vector2(place.x - from.x, place.y).length()
	return far >= was and far < now


func _draw() -> void:
	draw_set_transform_matrix(global_transform.affine_inverse())
	var blow := radius / SPEED / BLOW_TIME
	if blow < 1.0:
		_blow(BLOW * sqrt(blow), 0.7 * shine * (1.0 - blow))
	var center := DepthPlane.view_center(get_viewport())
	for late in RINGS:
		var size := radius - late
		if size > 8.0 and size < _call.reach:
			WaterRing.draw(self, center, _water, Vector2(_from.x, row), size, Color(COLOR, shine * (1.0 - size / _call.reach)), 1.0, WIDTH, broken)


func _blow(size: float, shine: float) -> void:
	_line.resize(BLOW_CORNERS + 1)
	_light.resize(BLOW_CORNERS + 1)
	for i in BLOW_CORNERS + 1:
		var turn := TAU * i / BLOW_CORNERS
		_line[i] = _from + Vector2.from_angle(turn) * size
		_light[i] = Color(COLOR, shine * pow(absf(cos(turn)), 3.0))
	draw_polyline_colors(_line, _light, WIDTH)
