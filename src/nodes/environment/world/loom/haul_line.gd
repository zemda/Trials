class_name HaulLine
extends HaulLift
## The dyed thread on his back leads through the hatch into the cloth. Once he stands under it, it goes tight and takes him up.

const TILE := 16.0
const STICKS := 18
const GRAVITY := 620.0
const BACK := Vector2(0.0, -17.0)

## tiles around it where it takes him
@export var size := Vector2i(2, 8)
## where it is sewn into the cloth, from here
@export var sewn := Vector2(0.0, -250.0)
## the lower rim of the hatch: half its width and how high it is over this point
@export var rim := Vector2(28.0, 172.0)
## px around it where it catches his back, everywhere when it has been on it from the start
@export var catches := INF
## px/s it flies to his back
@export var flies := 1400.0
@export var slack := 1.05
## px it shakes to the sides while it is tight
@export var tremble := 1.6
@export var color := Color(0.72, 0.47, 0.86)
@export var width := 2.0

var _taut := 0.0
var _hangs := false
var _start := Vector2.ZERO
var _end := Vector2.ZERO
var _body := VerletBody.new()
var _before := PackedVector2Array()
var _drawn := PackedVector2Array()

@onready var _line: Line2D = $Line


func _ready() -> void:
	super()
	_line.width = width + 2.0
	add_to_group(LevelManager.STANDS_STILL)
	for i in STICKS + 1:
		_body.add_point(sewn)
	for i in STICKS:
		_body.link(i, i + 1)
	_body.pinned[0] = 1
	_body.pinned[STICKS] = 1
	_body.keep = 0.985
	_body.iterations = 6
	_before = _body.points.duplicate()
	_drawn.resize(STICKS + 2)


func reset() -> void:
	super()
	_taut = 0.0
	_hangs = false
	for i in _before.size():
		_before[i] = _body.points[i]


func _physics_process(delta: float) -> void:
	if not _hangs:
		_hang()
	if not _hangs or not visible:
		return
	if _stands_in():
		_take()
	_line.z_index = _front() if is_pulling() else 0
	_taut = move_toward(_taut, 1.0 if is_pulling() else 0.0, delta / 0.09)
	var back := _back()
	_start = _start.move_toward(_leads_from(back), 900.0 * delta)
	for i in _before.size():
		_before[i] = _body.points[i]
	_body.points[0] = _start
	_end = _end.move_toward(back, flies * delta)
	_body.points[STICKS] = _end
	var reach := _start.distance_to(_end)
	_body.set_stick_length((reach * lerpf(slack, 0.99, _taut) + 5.0 * (1.0 - _taut)) / STICKS)
	_body.step(Vector2(0.0, GRAVITY), delta)


func _process(_delta: float) -> void:
	if not visible:
		return
	var fraction := Engine.get_physics_interpolation_fraction()
	_drawn[0] = sewn
	var from := _before[0].lerp(_body.points[0], fraction)
	var to := _before[STICKS].lerp(_body.points[STICKS], fraction)
	if is_pulling():
		to = to_local(_near_end(fraction, BACK))
	for i in _before.size():
		var share := i / float(STICKS)
		var tight := from.lerp(to, share) + Vector2(sin(share * PI * 3.0) * tremble * sin(_time * 95.0), 0.0)
		_drawn[i + 1] = _before[i].lerp(_body.points[i], fraction).lerp(tight, _taut)
	_line.points = _drawn
	_line.default_color = color.lightened(0.35 * _taut)


func comes_from() -> Vector2:
	return to_global(_start) if is_pulling() else Vector2.INF


## from the cloth to him, unless he starts up there
func _hang() -> void:
	var back := _back()
	if back.length() >= catches:
		visible = false
		return
	_hangs = true
	visible = back.y > sewn.y + 64.0
	_start = _leads_from(back)
	_end = back if catches == INF else _start
	for i in STICKS + 1:
		_body.points[i] = _start.lerp(_end, i / float(STICKS))
		_body.previous[i] = _body.points[i]


func _is_around_him() -> bool:
	return Rect2(Vector2(size) * TILE * -0.5, Vector2(size) * TILE).has_point(to_local(_player.global_position))


func _back() -> Vector2:
	return to_local(_player.global_position) + BACK


## it bends round the rim of the hatch
func _leads_from(back: Vector2) -> Vector2:
	if absf(back.x) < rim.x or back.y < -rim.y:
		return sewn
	return Vector2(signf(back.x) * rim.x, -rim.y)
