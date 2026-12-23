class_name WetBridge
extends Node2D
## A freshly painted bridge, its place is the left end of its top. A moment after his first step its two leaves give way, later they are hauled up again.

signal creaked
signal gave_way
signal is_up

enum State { LIES, CREAKS, HANGS, RISES }

const TOP := Vector2(128.0, 16.0)
## rad the leaves sink under him
const SINKS := 0.045
## px they tremble in the end
const TREMBLES := 1.2
## rad/s² they fall with, how fast that dies down, where their hinges stop them and what is left of the speed then
const FALLS := 17.0
const DIES_DOWN := 2.2
const STOPS := 1.52
const REBOUND := 0.3
## of its way up, there it waits while he is in between
const LETS_PASS := 0.8

## s from his first step until it gives way, from then until it goes up again, and until it lies there
@export var holds_for := 1.0
@export var hangs_for := 1.6
@export var rises_in := 0.7
## px of free air under it
@export var over := 112.0
@export_range(0, 2) var coat := 0

var _state := State.LIES
var _time := 0.0
var _angle := 0.0
var _speed := 0.0

@onready var _player: Player = GameManager.get_player()
@onready var _leaves: Array[AnimatableBody2D] = [$Left, $Right]
@onready var _shapes: Array[CollisionShape2D] = [$Left/Shape, $Right/Shape]
@onready var _looks: Array[Node2D] = [$Left/Look, $Right/Look]
@onready var _coats: Array[Sprite2D] = [$Left/Look/Coat, $Right/Look/Coat]
@onready var _drips: CPUParticles2D = $Drips
@onready var _spatter: CPUParticles2D = $Spatter
@onready var _runs_down := _coats[0].region_rect.size.y


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	for half in _coats:
		half.region_rect.position.y = _runs_down * coat
	_drips.lifetime = sqrt(2.0 * over / _drips.gravity.y)
	_spatter.lifetime = _drips.lifetime * 0.87


func reset() -> void:
	_enter(State.LIES)
	_turn(0.0)
	for leaf in _leaves:
		leaf.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_time += delta
	match _state:
		State.LIES:
			if _carries_him():
				_enter(State.CREAKS)
				creaked.emit()
		State.CREAKS:
			var share := minf(_time / holds_for, 1.0)
			_turn(SINKS * sqrt(share))
			_tremble(TREMBLES * share * share)
			if share == 1.0:
				_enter(State.HANGS)
				gave_way.emit()
		State.HANGS:
			_swing(delta)
			if _time > hangs_for:
				_enter(State.RISES)
		State.RISES:
			if _is_in_it():
				_time = minf(_time, rises_in * LETS_PASS)
			_turn(STOPS * (1.0 - smoothstep(0.0, rises_in, _time)))
			if _time >= rises_in:
				_enter(State.LIES)
				is_up.emit()


func _enter(state: State) -> void:
	_state = state
	_time = 0.0
	_speed = 0.0
	_tremble(0.0)
	var is_whole := state == State.LIES or state == State.CREAKS
	_drips.emitting = is_whole
	for shape in _shapes:
		shape.set_deferred(&"disabled", not is_whole)


func _swing(delta: float) -> void:
	_speed += (FALLS * cos(_angle) - DIES_DOWN * _speed) * delta
	if _angle + _speed * delta > STOPS:
		_speed *= -REBOUND
	_turn(_angle + _speed * delta)


# the runs under it would point aside when it hangs
func _turn(angle: float) -> void:
	_angle = angle
	_leaves[0].rotation = angle
	_leaves[1].rotation = -angle
	for half in _coats:
		half.region_rect.size.y = lerpf(_runs_down, TOP.y - 2.0, clampf((angle - SINKS) * 2.0, 0.0, 1.0))


func _tremble(px: float) -> void:
	_looks[0].position.y = px * sin(_time * 70.0)
	_looks[1].position.y = px * sin(_time * 83.0)


func _carries_him() -> bool:
	var body := _player.body_rect()
	return _player.is_on_floor() and not _player.is_dead \
			and Rect2(global_position - Vector2(0.0, 2.0), Vector2(TOP.x, 6.0)).intersects(Rect2(body.position.x, body.end.y, body.size.x, 1.0))


func _is_in_it() -> bool:
	return Rect2(global_position, TOP).grow(2.0).intersects(_player.body_rect())
