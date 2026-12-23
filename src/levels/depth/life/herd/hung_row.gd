class_name HungRow
extends WaterPlane
## Houses that are put away. Its children are Marker2D, each the place one hangs from.

const LONG_AGO := 100.0
const DEAD := 0.4
# in the picture of the hanger: the bend of its hook, and the ends of its arms from there
const HOOK := Vector2(92.0, 11.0)
const ARMS := Vector2(89.0, 50.0)
const LIMP := 0.97
const LAGS := 1.1
# the ring of a bell shakes them
const TUG := 15.0
const TUGS := 0.75
const RESTS := 1.1
const SHAKES := 6.0
const LATE := 0.16
const BESIDE := 90.0

## taken in turn by the places, an empty one is a hanger whose house has gone out
@export var builds: Array[HouseBuild] = []
## all hang on it
@export var rail: Texture2D
@export var hanger: Texture2D
## dead windows, only a bell lights them for a while
@export var asleep := false
## px to each side
@export var sways := 6.0
@export var sway_time := 9.0
@export var dice := 1
## 0 only moves when a bell rings
@export_range(0, 6) var ticks_per_picture := 2

var _painters: Array[HousePainter] = []
var _poses: Array[HousePose] = []
var _places := PackedVector2Array()
var _turns := PackedFloat32Array()
# s since the ring went by
var _rang := PackedFloat32Array()
var _time := 0.0
var _windows: Node2D


func _init() -> void:
	add_to_group(BellWave.HEARERS)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	for i in get_child_count():
		var painter := HousePainter.new()
		painter.build = builds[i % builds.size()]
		painter.water = water
		painter.mirrored = false
		_painters.append(painter)
		var pose := HousePose.new()
		_places.append((get_child(i) as Node2D).position)
		pose.at = Vector2(_places[i].x, row)
		_poses.append(pose)
		_turns.append(rng.randf())
		_rang.append(LONG_AGO)
		pose.dark = 1.0 if asleep else 0.0
	if asleep:
		_windows = Node2D.new()
		_windows.material = material
		_windows.draw.connect(_draw_windows)
		add_child(_windows, false, INTERNAL_MODE_FRONT)
		set_instance_shader_parameter(HouseFigure.DARK, DEAD)
	set_physics_process(ticks_per_picture > 0)
	super()


func _follow_view() -> void:
	super()
	if _windows != null:
		for of: StringName in [HouseFigure.DEPTH, HouseFigure.WATERLINE]:
			_windows.set_instance_shader_parameter(of, get_instance_shader_parameter(of))


func ring_passes(from: Vector2, was: float, now: float, _what: BellWave.Call) -> bool:
	for i in _places.size():
		if BellWave.passes(from, was, now, Vector2(_places[i].x, row)):
			_rang[i] = 0.0
			set_physics_process(true)
	return false


func _physics_process(delta: float) -> void:
	var ticks := maxi(ticks_per_picture, 2)
	if (Engine.get_physics_frames() + dice) % ticks > 0:
		return
	_time += delta * ticks
	var last := LONG_AGO
	for i in _rang.size():
		_rang[i] = minf(_rang[i] + delta * ticks, LONG_AGO)
		last = minf(last, _rang[i])
	if ticks_per_picture == 0 and last > SHAKES:
		set_physics_process(false)
	queue_redraw()
	if _windows != null and (last < SHAKES or _windows.visible):
		_windows.visible = last < SHAKES
		_windows.queue_redraw()


func _draw() -> void:
	var half := view_rect(get_viewport()).size * 0.5 / depth_scale
	if rail != null:
		var size := rail.get_size()
		var from := _places[0].x - size.x
		draw_texture_rect(rail, Rect2(from, _places[0].y - size.y * 0.5, _places[-1].x + size.x - from, size.y), true, HousePainter.BODY)
	for i in _poses.size():
		var build := _painters[i].build
		var place := _places[i]
		if build == null:
			_draw_hanger(place, 1.0, sways * sin(TAU * (_time / sway_time + _turns[i])))
			continue
		if ticks_per_picture > 0 and absf(place.x - _center.x) > half.x + build.half() + BESIDE:
			continue
		var ridge := place.y + _drop(build)
		if ticks_per_picture > 0 and (ridge > _center.y + half.y or ridge + build.ridge + build.upper + build.lower < _center.y - half.y):
			continue
		_hang(i, Vector2(place.x, ridge))
		_draw_hanger(place, _fits(build), _poses[i].at.x - place.x)
		_painters[i].paint(self, _poses[i], _center, depth_scale)


func _draw_windows() -> void:
	for i in _poses.size():
		if _rang[i] < SHAKES and _painters[i].build != null:
			_painters[i].paint_windows(_windows, _poses[i], _center, depth_scale)


func _hang(i: int, ridge: Vector2) -> void:
	var build := _painters[i].build
	var pose := _poses[i]
	var turn := TAU * (_time / sway_time + _turns[i])
	var over := water - ridge.y - build.ridge
	pose.at.x = ridge.x + sways * sin(turn)
	pose.sink = build.stands - over - _pulled(_rang[i])
	pose.flare = 2.0 * exp(-RESTS * _rang[i]) - 1.0 if asleep else exp(-WalkingHouse.CALM * _rang[i])
	var lag := sways * (1.7 * sin(turn - LAGS) - sin(turn))
	var high := over + 4.0 - (build.upper + build.lower) * LIMP + _pulled(_rang[i] - LATE) * 1.8
	for foot in pose.feet.size():
		var side := foot % 2 * 2.0 - 1.0
		var own := sin(turn * 1.3 + foot * 2.1)
		pose.feet[foot] = Vector3(pose.at.x + build.hips * side + lag + own * 3.0, high + own * 2.0, row + (build.depth if foot > 1 else 0.0) + own * 6.0)


func _pulled(ago: float) -> float:
	return TUG * exp(-RESTS * ago) * sin(TAU * TUGS * ago) if ago > 0.0 and ago < SHAKES else 0.0


func _drop(build: HouseBuild) -> float:
	return ARMS.y * _fits(build)


func _fits(build: HouseBuild) -> float:
	return build.deck.y / ARMS.x


func _draw_hanger(place: Vector2, fits: float, leans: float) -> void:
	draw_set_transform_matrix(Transform2D(Vector2(fits, 0.0), Vector2(leans / ARMS.y, fits), place))
	draw_texture(hanger, -HOOK, HousePainter.BODY)
