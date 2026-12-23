class_name ShipCat
extends Sprite2D

const WAITS := 260.0
const HURRIES := 48.0
const LOST := 330.0
const PICTURE := 24.0
const GRAVITY := 1000.0
const CROUCH := 0.1
const SETTLE := 0.22
const FEET := Vector2(0.2, 0.72)
const SITS := 24
const LEAPS := 24
const SIT_SECONDS := 2.4

var _law: WorldLaw
var _time: AirTime
var _player: Player:
	get:
		return GameManager.get_player()
var _seats: Array[CatSeat]
var _until := PackedInt32Array([0])
var _high := PackedFloat32Array([0.0])
var _leapt := 0
var _found := 0
var _goal := 0
var _passed := 0
var _starts_over := true

@onready var _crouch := roundi(CROUCH * Engine.physics_ticks_per_second)
@onready var _settle := roundi(SETTLE * Engine.physics_ticks_per_second)


func _ready() -> void:
	_law = WorldLaw.of(self)
	_time = AirTime.of(self)
	add_to_group(LevelManager.RESETS)
	_law.passed.connect(func(ticks: int) -> void: _passed += ticks)
	_law.flow_changed.connect(_on_flow_changed)


func reset() -> void:
	_starts_over = true


func _physics_process(_delta: float) -> void:
	if not _player.is_node_ready():
		return
	if _starts_over and not _player.is_dead:
		_starts_over = false
		_sit_before_him()
	elif global_position.x < _player.global_position.x - LOST:
		_be_there_already()
	if _passed == 0:
		return
	_leapt = clampi(_leapt + _passed, _until[_found], _until[_goal])
	_passed = 0
	while _goal > _found and _leapt <= _until[_goal - 1]:
		_goal -= 1
	if _sits() and _seats[_goal].global_position.x < _player.global_position.x + HURRIES:
		_go_on()
	_show()


func _on_flow_changed(flow: int) -> void:
	if flow > 0 and _sits() and _seats[_goal].global_position.x < _player.global_position.x + WAITS:
		_go_on()


func _sits() -> bool:
	return _leapt == _until[_goal]


func _go_on() -> void:
	if _goal + 1 < _seats.size() and _seats[_goal + 1].is_open():
		_goal += 1


func _sit_before_him() -> void:
	if _seats.is_empty():
		_measure()
	var seat := 0
	while seat + 1 < _seats.size() and _seats[seat].global_position.x < _player.global_position.x:
		seat += 1
	_sit_on(seat)


func _be_there_already() -> void:
	var middle := _player.camera.get_screen_center_position().x
	var reach := get_viewport_rect().size.x * 0.5 / _player.camera.zoom.x + PICTURE
	if global_position.x > middle - reach:
		return
	for seat in range(_goal + 1, _seats.size()):
		if _seats[seat].is_first and _seats[seat].global_position.x > middle + reach:
			_sit_on(seat)
			return


func _sit_on(seat: int) -> void:
	_found = seat
	_goal = seat
	_leapt = _until[seat]
	_show()
	reset_physics_interpolation()


func _measure() -> void:
	_seats.assign(get_tree().get_nodes_in_group(CatSeat.GROUP))
	for i in range(1, _seats.size()):
		var way := _seats[i].global_position - _seats[i - 1].global_position
		_high.append(10.0 + 0.16 * absf(way.x) + 0.25 * maxf(-way.y, 0.0))
		_until.append(_until[i - 1] + _crouch + _flight(i) + _settle)


func _flight(leap: int) -> int:
	return ceili(sqrt(8.0 * _high[leap] / GRAVITY) * Engine.physics_ticks_per_second)


func _show() -> void:
	if _sits():
		global_position = _seats[_goal].place(0)
		frame = int(fposmod(_time.now() / SIT_SECONDS, 1.0) * SITS)
		return
	var flight := _flight(_goal)
	var flown := _leapt - _until[_goal - 1] - _crouch
	var way := clampf(float(flown) / flight, 0.0, 1.0)
	var from := _seats[_goal - 1].place(-maxi(flown, 0))
	var to := _seats[_goal].place(maxi(flight - flown, 0))
	global_position = from.lerp(to, way) - Vector2(0.0, 4.0 * _high[_goal] * way * (1.0 - way))
	flip_h = to.x < from.x
	var pose := lerpf(FEET.x, FEET.y, way)
	if flown < 0:
		pose = FEET.x * (1.0 + float(flown) / _crouch)
	elif flown > flight:
		pose = lerpf(FEET.y, 1.0, float(flown - flight) / _settle)
	frame = SITS + mini(int(pose * LEAPS), LEAPS - 1)
