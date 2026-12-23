class_name BloodClock
extends FrontClock
## the time of the blood: every beat of his brings it nearer, and it never falls far behind him

## ticks it gains on each tick while it comes closer
const RUSH := 2
## tiles he may be in the air ahead of the ledge and still come down on it
const HOP := 5.0

## tiles each beat of his brings it
@export var nearer := 3.0
## tiles behind where he last stood beyond which it hurries
@export var farthest := 20.0
## it stays where it is until he has left the ledge of the flag by that many tiles
@export var head_start := 0.0
## while he waits there it draws back until it is that many tiles behind him, 0 where it only stands still
@export var falls_back := 0.0

var _owed := 0
var _held := 0
## a throw or a jump does not drag it along
var _stood := Vector2.ZERO
var _began := Vector2.INF


func _ready() -> void:
	super()
	add_to_group(LevelManager.KEEPS)
	_stood = _player.global_position
	(get_tree().get_first_node_in_group(Heartbeat.GROUP) as Heartbeat).answered.connect(_on_answered)


## something is in its way for that many s
func hold(seconds: float) -> void:
	_held = roundi(seconds * Engine.physics_ticks_per_second)


func reset() -> void:
	super()
	_owed = 0
	_held = 0
	_stood = Vector2.INF
	_began = Vector2.INF


## a flag taken alive is a place to stand like the one he comes back to
func keep() -> void:
	_owed = 0
	_held = 0
	_began = Vector2.INF


func _on_answered() -> void:
	var blood := _blood()
	if _area.has_point(_player.global_position) and not _waits():
		_owed += roundi(nearer / blood.speed * Engine.physics_ticks_per_second)


func _on_passed(by: int) -> void:
	if _waits():
		if falls_back > 0.0 and _began != Vector2.INF:
			_draw_back(by)
		return
	if _held > 0:
		_held -= by
		return
	var rush := mini(_owed, RUSH)
	_owed -= rush
	var blood := _blood()
	if _player.is_on_floor() or _stood == Vector2.INF:
		_stood = _player.global_position
	if _ahead_of(blood.global_position) > farthest * TILE:
		rush = RUSH
	super(by + rush)


func _waits() -> bool:
	if head_start <= 0.0:
		return false
	var here := _player.global_position
	if _area.has_point(here):
		if _player.is_on_floor():
			if _began == Vector2.INF:
				_began = here
			_stood = here
		elif _began != Vector2.INF and _along(here - _began) > (head_start + HOP) * TILE:
			_stood = here
	return _began == Vector2.INF or _ahead_of(_began) < head_start * TILE


func _draw_back(by: int) -> void:
	var blood := _blood()
	var tiles := _along(_began - blood.place_at(0)) / TILE - falls_back
	ticks = maxi(ticks - by, roundi(tiles / blood.speed * Engine.physics_ticks_per_second))


func _ahead_of(place: Vector2) -> float:
	return _along(_stood - place)


func _along(way: Vector2) -> float:
	return way.dot(Vector2.from_angle(_blood().rotation))


func _blood() -> Wave:
	return pieces.front() as Node as Wave
