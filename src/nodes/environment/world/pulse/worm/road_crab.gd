class_name RoadCrab
extends Node2D
## grazes on a worm's road and hides from the worms

signal bolts

const TILE := 16.0
const STEPS := 4
const CLAWS_UP := 4
const STRIDE := 3.0
const GRAZES := 0.7
const LISTENS := 2.0

@export var road: WormRoad
## where it hides, in tiles from here: over to the edge, then down
@export var hole := Vector2(4.0, 3.0)
## tiles from it to a head that makes it run
@export var hears := 22.0
## tiles a second
@export var pace := 15.0
## px to both sides
@export var span := 12.0

var _way: RoutePath
var _gone := 0.0
var _clock := 0.0
var _place := 0.0
var _home := Vector2.ZERO

@onready var _picture: Sprite2D = $Picture


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	process_physics_priority = -2
	_home = position
	_clock = _home.x * 0.13
	_way = RoutePath.new(PackedVector2Array([Vector2.ZERO, Vector2(hole.x, 0.0) * TILE, hole * TILE]), false)
	(func() -> void: _place = road.distance_of(global_position)).call_deferred()


func _physics_process(delta: float) -> void:
	if not road.is_awake():
		return
	var flees := road.is_held(_place - hears * TILE, _place + LISTENS * TILE)
	if flees and _gone == 0.0:
		bolts.emit()
	_gone = move_toward(_gone, _way.total if flees else 0.0, pace * TILE * delta)
	if _gone > 0.0:
		position = _home + _way.point_at(_gone)
		_picture.frame = CLAWS_UP if _gone == _way.total else int(_gone / STRIDE) % STEPS
		return
	_clock += delta
	var step := span * sin(_clock * GRAZES)
	position = _home + Vector2(step, 0.0)
	_picture.frame = int(absf(step) / STRIDE) % STEPS


func reset() -> void:
	_gone = 0.0
	position = _home
	reset_physics_interpolation()
