class_name Gamble
extends Node2D
## luck as a way round a hard part: whoever gets in is thrown to the lamp ahead or back to the one behind
## the level's dice fall before he comes, and it throws once in a life

const TILE := 16.0
## half a view and some more, nothing moves for a player further off
const NEAR := Vector2(480.0, 320.0)
## times a second the lamps change while it waits, and how often at least before it throws
const WAITING_PACE := 1.3
const CHANGES := 8.0
const WAITING_LEAN := 0.2
## seconds the last lamp burns before the throw
const REST := 0.3
## px/s he is let go with, he stands still after a step
const SET_DOWN := Vector2(90.0, 60.0)

## where he gets in, in tiles
@export var mouth := Vector2(2.5, 1.0)
## from here to the floor he is set down on, in tiles
@export var ahead := Vector2(30.0, 0.0)
@export var behind := Vector2(-30.0, 0.0)
## how high the two ways go, in tiles
@export var ahead_rise := 10.0
@export var behind_rise := 4.0
@export_range(0.0, 1.0) var chance := 0.5
## seconds until the throw and in the air
@export var fuse := 1.5
@export var flight := 1.5
## what he carries away from it
@export var mark: PackedScene

# counts the changes of the lamps, on even numbers it points straight ahead, on odd ones straight back
var _phase := 0.0
var _is_lucky := false
## what happens from the moment he is in, stepped by hand so he and it move in the same tick
var _show: Tween
var _entry: Rect2
var _player: Player:
	get:
		return GameManager.get_player()

@onready var _ahead: GambleWay = $Ahead
@onready var _behind: GambleWay = $Behind
@onready var _tick: AudioStreamPlayer2D = $Tick
@onready var _shot: AudioStreamPlayer2D = $Shot


func _ready() -> void:
	# ahead of the player
	process_physics_priority = -10
	_is_lucky = randf() < chance
	_entry = Rect2(global_position - mouth * TILE / 2.0, mouth * TILE)
	_ahead.lead(global_position, global_position + ahead * TILE, ahead_rise * TILE)
	_behind.lead(global_position, global_position + behind * TILE, behind_rise * TILE)
	_turn_to(0.0, WAITING_LEAN)


func _physics_process(delta: float) -> void:
	if _show != null:
		_show.custom_step(delta)
		return
	var away := (_player.global_position - _middle()).abs()
	if away.x > NEAR.x or away.y > NEAR.y:
		return
	_turn_to(_phase + WAITING_PACE * delta, WAITING_LEAN)
	if _has_him() and not _player.is_dead and not _player.is_carried:
		_play()


func _has_him() -> bool:
	return _entry.has_point(_player.global_position) and _player.velocity.y >= 0.0


func _is_heard() -> bool:
	return true


## what it is near to is measured from here
func _middle() -> Vector2:
	return global_position


## 1 when it points all the way ahead, -1 all the way back
func _point(_lean: float) -> void:
	pass


## where he sits until it throws
func _seat() -> Vector2:
	return global_position


func _play() -> void:
	_player.carry(Vector2.ZERO)
	var way := _ahead if _is_lucky else _behind
	var last := ceilf(_phase + CHANGES)
	if (int(last) % 2 == 0) != _is_lucky:
		last += 1.0
	_show = create_tween()
	_show.pause()
	_show.tween_method(_spin, _phase, last, fuse - REST).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show.tween_interval(REST)
	_swing(way)
	_show.tween_callback(_throw.bind(way))
	_show.tween_method(func(part: float) -> void: _fly_to(way.at(part)), 0.0, 1.0, flight)
	_show.tween_callback(_set_down.bind(way))


## what it does with him between the last lamp and the throw
func _swing(_way: GambleWay) -> void:
	pass


func _spin(phase: float) -> void:
	_turn_to(phase, 1.0)
	if _player.is_carried:
		_player.global_position = _seat()


func _turn_to(phase: float, reach: float) -> void:
	_phase = phase
	var lean := cos(PI * phase)
	_point(lean * reach)
	if _ahead.lit != (lean >= 0.0) or _ahead.lit == _behind.lit:
		_ahead.lit = lean >= 0.0
		_behind.lit = not _ahead.lit
		if _is_heard():
			_tick.play()


func _throw(way: GambleWay) -> void:
	way.set_out_from(_player.global_position)
	_shot.play()
	_player.camera.shake(6.0, 0.35)
	if mark != null:
		LevelManager.of(self).add_child(mark.instantiate())


func _set_down(way: GambleWay) -> void:
	set_physics_process(false)
	if _player.is_carried:
		_player.launch(SET_DOWN * Vector2(way.side(), 1.0))
		_player.camera.shake(4.0, 0.25)


# as speed, so the camera keeps up
func _fly_to(to: Vector2) -> void:
	if _player.is_carried:
		_player.velocity = (to - _player.global_position) * Engine.physics_ticks_per_second
