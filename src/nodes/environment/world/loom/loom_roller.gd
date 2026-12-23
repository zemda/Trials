class_name LoomRoller
extends Node
## One picture after the other. He stands on a finished one, its edge flashes from side to side, that is the flag, and he rides down on it.

## a new picture begins
signal begun(index: int)
## nothing is left to weave
signal ended

## px he stands from the side, the next picture runs away from it
const FROM_SIDE := 64.0
## px every second flag stands further out, "show me the way" is found by where he comes back
const STEP_OUT := 10.0

## which one to start with, for trying
@export var starts_with := 0
## off, a death leads back to the last flag before the loom
@export var is_flag := true
@export var flash_time := 0.35
@export var sinks_in := 1.6

@export_storage var wound := 0

var _pictures: Array[LoomPicture] = []
var _time := 0.0
var _is_taken := false
var _cloth: LoomCloth

## the upper edge on its way down
@onready var _ride: AnimatableBody2D = $"../Ride"
@onready var _ride_shape: CollisionShape2D = $"../Ride/Shape"
@onready var _sunk: Node2D = $"../Web/Sunk"
@onready var _flag: Checkpoint = $"../Flag"
@onready var _batten: LoomBatten = $"../Batten"
@onready var _turns: SoundLoop = $"../Turns"
@onready var _figures: LoomFigures = $"../Web/Sunk/Figures"


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_cloth = get_parent()
	_pictures.assign($"../Web/Sunk/Pictures".get_children())
	wound = starts_with
	_cloth.strip_done.connect(_on_strip_done)
	# the cloth is ready after its children
	reset.call_deferred()


func reset() -> void:
	_begin()


func picture() -> LoomPicture:
	return _pictures[wound]


func is_last() -> bool:
	return wound == _pictures.size() - 1


func _physics_process(delta: float) -> void:
	if not _is_taken:
		if is_last() or not _is_on_top():
			_time = 0.0
			return
		_leave_the_rest()
		if _cloth.done < _cloth.ways.size():
			return
	_time += delta
	var at := _time - _pictures[wound - 1 if _is_taken else wound].rests
	if at < 0.0:
		return
	if at < flash_time:
		_flash(at / flash_time)
		return
	if not _is_taken:
		_take()
	_sink(minf((at - flash_time) / sinks_in, 1.0))


func _is_on_top() -> bool:
	return _cloth.his_level() == _cloth.ways.size() and (_time > 0.0 or GameManager.get_player().is_on_floor())


func _leave_the_rest() -> void:
	if _cloth.done == _cloth.ways.size() - 1:
		_cloth.finish_strip()
	elif _cloth.done < _cloth.ways.size():
		_cloth.leave_black()


func _flash(share: float) -> void:
	_ride.position.y = _cloth.corner().y
	var wide := _cloth.extent().x * share
	var edge: ClothEdge = _cloth.edges.back()
	if _cloth.ways[-1] < 0:
		edge.sew(0.0, wide)
	else:
		edge.sew(_cloth.extent().x - wide, _cloth.extent().x)


func _take() -> void:
	(_cloth.edges.back() as ClothEdge).sew_whole()
	LoomMemory.keep(wound, _cloth, _figures.best())
	_is_taken = true
	wound += 1
	if is_flag:
		_place_flag()
		_flag.take()


func _sink(share: float) -> void:
	_turns.stir()
	var rows := smoothstep(0.0, 1.0, share) * _cloth.strip * _cloth.ways.size()
	_cloth.sink(rows)
	_ride_shape.set_deferred(&"disabled", false)
	_ride.position.y = _cloth.corner().y + rows * _cloth.cell
	_sunk.position.y = _hem() + rows * _cloth.cell
	if share == 1.0:
		_begin()


func _begin() -> void:
	_time = 0.0
	_is_taken = false
	_ride_shape.set_deferred(&"disabled", true)
	_sunk.position.y = _hem()
	for i in _pictures.size():
		_pictures[i].turn_on(i == wound)
	_batten.strikes = 2 if is_last() else 3
	_cloth.weave(picture(), _pictures[maxi(wound - 1, 0)].texture, LoomMemory.is_black(wound - 1))
	_figures.reset()
	_place_flag()
	begun.emit(wound)


func _hem() -> float:
	return _cloth.extent().y + _cloth.head * LoomCloth.TILE - _cloth.hem * _cloth.cell


func _place_flag() -> void:
	var from_side := FROM_SIDE - STEP_OUT * floorf(wound / 2.0)
	var hem := _cloth.corner() + Vector2(from_side, _cloth.extent().y - _cloth.hem * _cloth.cell - 3.0)
	if picture().ways[0] < 0:
		hem.x += _cloth.extent().x - from_side * 2.0
	_flag.position = hem


func _on_strip_done(index: int) -> void:
	if is_last() and index == _cloth.ways.size() - 1:
		LoomMemory.keep(wound, _cloth, _figures.best())
		ended.emit()
